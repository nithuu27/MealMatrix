package com.mealmatrix.controller;

import com.mealmatrix.entity.FamilyEntity;
import com.mealmatrix.entity.FamilyMemberProfile;
import com.mealmatrix.service.FamilyService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import java.util.List;
import java.util.Map;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/families")
public class FamilyController {
    private final FamilyService familyService;

    public FamilyController(FamilyService familyService) {
        this.familyService = familyService;
    }

    public record CreateFamilyRequest(
        @NotBlank String name,
        String description,
        int expectedMembers,
        String region,
        String currencyCode
    ) {}

    public record JoinFamilyRequest(
        @NotBlank String code,
        String displayName,
        String relationship
    ) {}

    @PostMapping
    public ResponseEntity<Map<String, Object>> create(
        Authentication auth,
        @Valid @RequestBody CreateFamilyRequest req
    ) {
        return ResponseEntity.status(HttpStatus.CREATED).body(
            familyService.createFamily(
                auth.getName(), req.name(), req.description(),
                req.expectedMembers(), req.region(), req.currencyCode()
            )
        );
    }

    @GetMapping("/me")
    public List<FamilyEntity> myFamilies(Authentication auth) {
        return familyService.getMyFamilies(auth.getName());
    }

    @PostMapping("/{familyId}/join-code")
    public Map<String, Object> rotateJoinCode(
        Authentication auth,
        @PathVariable String familyId,
        @RequestParam(defaultValue = "30") int validDays
    ) {
        return familyService.rotateJoinCode(familyId, auth.getName(), validDays);
    }

    @DeleteMapping("/{familyId}/join-code")
    public Map<String, Object> revokeJoinCodes(Authentication auth, @PathVariable String familyId) {
        familyService.revokeJoinCodes(familyId, auth.getName());
        return Map.of("status", "revoked");
    }

    @PostMapping("/join")
    public Map<String, Object> joinByCode(Authentication auth, @Valid @RequestBody JoinFamilyRequest req) {
        return familyService.joinByCode(auth.getName(), req.code(), req.displayName(), req.relationship());
    }

    @GetMapping("/{familyId}/members")
    public List<FamilyMemberProfile> listMembers(Authentication auth, @PathVariable String familyId) {
        return familyService.listMembers(familyId, auth.getName());
    }

    @PostMapping("/{familyId}/members")
    public FamilyMemberProfile saveMember(
        Authentication auth,
        @PathVariable String familyId,
        @RequestBody FamilyMemberProfile payload
    ) {
        return familyService.addOrUpdateMember(familyId, auth.getName(), payload);
    }

    @DeleteMapping("/{familyId}/members/{memberId}")
    public Map<String, Object> deleteMember(
        Authentication auth,
        @PathVariable String familyId,
        @PathVariable String memberId
    ) {
        familyService.deleteMember(familyId, memberId, auth.getName());
        return Map.of("status", "deleted");
    }
}
