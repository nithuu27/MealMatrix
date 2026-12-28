package com.mealmatrix.repository;

import com.mealmatrix.entity.FamilyJoinCode;
import java.util.List;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;

public interface FamilyJoinCodeRepository extends JpaRepository<FamilyJoinCode, String> {
    Optional<FamilyJoinCode> findByCodeIgnoreCaseAndActiveTrue(String code);
    List<FamilyJoinCode> findByFamilyIdAndActiveTrue(String familyId);
}
