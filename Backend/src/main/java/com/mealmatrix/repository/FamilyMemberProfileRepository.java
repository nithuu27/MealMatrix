package com.mealmatrix.repository;

import com.mealmatrix.entity.FamilyMemberProfile;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;

public interface FamilyMemberProfileRepository extends JpaRepository<FamilyMemberProfile, String> {
    List<FamilyMemberProfile> findByFamilyId(String familyId);
}
