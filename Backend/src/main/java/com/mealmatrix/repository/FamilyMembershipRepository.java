package com.mealmatrix.repository;

import com.mealmatrix.entity.FamilyMembership;
import java.util.List;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;

public interface FamilyMembershipRepository extends JpaRepository<FamilyMembership, String> {
    List<FamilyMembership> findByUserId(String userId);
    List<FamilyMembership> findByFamilyId(String familyId);
    Optional<FamilyMembership> findByFamilyIdAndUserId(String familyId, String userId);
    boolean existsByFamilyIdAndUserId(String familyId, String userId);
}
