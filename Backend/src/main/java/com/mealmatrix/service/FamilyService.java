package com.mealmatrix.service;

import com.mealmatrix.entity.FamilyEntity;
import com.mealmatrix.entity.FamilyJoinCode;
import com.mealmatrix.entity.FamilyMemberProfile;
import com.mealmatrix.entity.FamilyMembership;
import com.mealmatrix.exception.ApiException;
import com.mealmatrix.repository.FamilyJoinCodeRepository;
import com.mealmatrix.repository.FamilyMemberProfileRepository;
import com.mealmatrix.repository.FamilyMembershipRepository;
import com.mealmatrix.repository.FamilyRepository;
import java.security.SecureRandom;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class FamilyService {
    private static final String CODE_ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
    private final SecureRandom random = new SecureRandom();

    private final FamilyRepository familyRepo;
    private final FamilyMembershipRepository membershipRepo;
    private final FamilyJoinCodeRepository joinCodeRepo;
    private final FamilyMemberProfileRepository profileRepo;

    public FamilyService(
        FamilyRepository familyRepo,
        FamilyMembershipRepository membershipRepo,
        FamilyJoinCodeRepository joinCodeRepo,
        FamilyMemberProfileRepository profileRepo
    ) {
        this.familyRepo = familyRepo;
        this.membershipRepo = membershipRepo;
        this.joinCodeRepo = joinCodeRepo;
        this.profileRepo = profileRepo;
    }

    /** Enforces strict family-level isolation — throws 403 if user is not a member. */
    public FamilyMembership requireMembership(String familyId, String userId) {
        return membershipRepo.findByFamilyIdAndUserId(familyId, userId)
            .orElseThrow(() -> new ApiException(HttpStatus.FORBIDDEN, "Access denied for this family."));
    }

    public void requireOwner(String familyId, String userId) {
        FamilyMembership m = requireMembership(familyId, userId);
        if (!"OWNER".equals(m.memberRole)) {
            throw new ApiException(HttpStatus.FORBIDDEN, "Only the family owner can perform this action.");
        }
    }

    @Transactional
    public Map<String, Object> createFamily(
        String userId,
        String name,
        String description,
        int expectedMembers,
        String region,
        String currencyCode
    ) {
        FamilyEntity family = new FamilyEntity();
        family.id = UUID.randomUUID().toString();
        family.ownerUserId = userId;
        family.name = name.trim();
        family.description = description;
        family.expectedMembers = Math.max(1, expectedMembers);
        family.region = region;
        family.currencyCode = (currencyCode == null || currencyCode.isBlank()) ? "INR" : currencyCode.trim().toUpperCase();
        familyRepo.save(family);

        FamilyMembership membership = new FamilyMembership();
        membership.id = UUID.randomUUID().toString();
        membership.familyId = family.id;
        membership.userId = userId;
        membership.memberRole = "OWNER";
        membershipRepo.save(membership);

        FamilyJoinCode joinCode = generateCodeInternal(family.id, userId, 30);
        return Map.of("family", family, "joinCode", joinCode.code, "joinCodeExpiresAt", joinCode.expiresAt.toString());
    }

    public List<FamilyEntity> getMyFamilies(String userId) {
        List<String> ids = membershipRepo.findByUserId(userId).stream()
            .map(m -> m.familyId)
            .toList();
        return familyRepo.findAllById(ids);
    }

    @Transactional
    public Map<String, Object> rotateJoinCode(String familyId, String userId, int validDays) {
        requireOwner(familyId, userId);
        revokeActiveCodes(familyId);
        FamilyJoinCode code = generateCodeInternal(familyId, userId, Math.max(1, Math.min(validDays, 90)));
        return Map.of("code", code.code, "expiresAt", code.expiresAt.toString());
    }

    @Transactional
    public void revokeJoinCodes(String familyId, String userId) {
        requireOwner(familyId, userId);
        revokeActiveCodes(familyId);
    }

    private void revokeActiveCodes(String familyId) {
        for (FamilyJoinCode old : joinCodeRepo.findByFamilyIdAndActiveTrue(familyId)) {
            old.active = false;
            joinCodeRepo.save(old);
        }
    }

    @Transactional
    public Map<String, Object> joinByCode(String userId, String rawCode, String displayName, String relationship) {
        String normalized = rawCode == null ? "" : rawCode.trim().toUpperCase();
        FamilyJoinCode joinCode = joinCodeRepo.findByCodeIgnoreCaseAndActiveTrue(normalized)
            .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Invalid or revoked family join code."));

        if (joinCode.expiresAt.isBefore(Instant.now())) {
            throw new ApiException(HttpStatus.GONE, "This family join code has expired.");
        }
        if (membershipRepo.existsByFamilyIdAndUserId(joinCode.familyId, userId)) {
            throw new ApiException(HttpStatus.CONFLICT, "You are already a member of this family.");
        }

        FamilyMembership membership = new FamilyMembership();
        membership.id = UUID.randomUUID().toString();
        membership.familyId = joinCode.familyId;
        membership.userId = userId;
        membership.memberRole = "MEMBER";
        membershipRepo.save(membership);

        FamilyMemberProfile profile = new FamilyMemberProfile();
        profile.id = UUID.randomUUID().toString();
        profile.familyId = joinCode.familyId;
        profile.userId = userId;
        profile.displayName = (displayName == null || displayName.isBlank()) ? "Family Member" : displayName.trim();
        profile.relationship = (relationship == null || relationship.isBlank()) ? "Member" : relationship.trim();
        profileRepo.save(profile);

        FamilyEntity family = familyRepo.findById(joinCode.familyId)
            .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Family not found."));
        return Map.of("family", family, "memberProfile", profile);
    }

    public List<FamilyMemberProfile> listMembers(String familyId, String userId) {
        requireMembership(familyId, userId);
        return profileRepo.findByFamilyId(familyId);
    }

    @Transactional
    public FamilyMemberProfile addOrUpdateMember(String familyId, String userId, FamilyMemberProfile payload) {
        requireMembership(familyId, userId);
        FamilyMemberProfile profile = (payload.id != null && !payload.id.isBlank())
            ? profileRepo.findById(payload.id).orElse(new FamilyMemberProfile())
            : new FamilyMemberProfile();

        if (profile.id == null) {
            profile.id = UUID.randomUUID().toString();
            profile.familyId = familyId;
        } else if (!familyId.equals(profile.familyId)) {
            throw new ApiException(HttpStatus.FORBIDDEN, "Cannot modify a member from another family.");
        }

        profile.displayName = payload.displayName;
        profile.relationship = payload.relationship == null ? "Member" : payload.relationship;
        profile.ageGroup = payload.ageGroup == null ? "Adult" : payload.ageGroup;
        profile.dietType = payload.dietType == null ? "Vegetarian" : payload.dietType;
        profile.portionFactor = payload.portionFactor > 0 ? payload.portionFactor : 1.0;
        profile.dailyCalorieTarget = Math.max(500, payload.dailyCalorieTarget);
        profile.preferencesCsv = payload.preferencesCsv;
        profile.dislikesCsv = payload.dislikesCsv;
        profile.allergiesCsv = payload.allergiesCsv;
        profile.notes = payload.notes;
        profile.updatedAt = Instant.now();
        return profileRepo.save(profile);
    }

    @Transactional
    public void deleteMember(String familyId, String memberId, String userId) {
        requireOwner(familyId, userId);
        FamilyMemberProfile profile = profileRepo.findById(memberId)
            .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Member not found."));
        if (!familyId.equals(profile.familyId)) {
            throw new ApiException(HttpStatus.FORBIDDEN, "Cannot delete a member from another family.");
        }
        profileRepo.delete(profile);
    }

    private FamilyJoinCode generateCodeInternal(String familyId, String creatorId, int validDays) {
        FamilyJoinCode jc = new FamilyJoinCode();
        jc.id = UUID.randomUUID().toString();
        jc.familyId = familyId;
        jc.code = "MM-" + chunk() + "-" + chunk();
        jc.active = true;
        jc.expiresAt = Instant.now().plus(validDays, ChronoUnit.DAYS);
        jc.createdByUserId = creatorId;
        return joinCodeRepo.save(jc);
    }

    private String chunk() {
        StringBuilder sb = new StringBuilder(4);
        for (int i = 0; i < 4; i++) {
            sb.append(CODE_ALPHABET.charAt(random.nextInt(CODE_ALPHABET.length())));
        }
        return sb.toString();
    }
}
