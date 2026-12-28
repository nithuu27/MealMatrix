package com.mealmatrix.repository;

import com.mealmatrix.entity.BudgetEntity;
import java.util.List;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;

public interface BudgetRepository extends JpaRepository<BudgetEntity, String> {
    List<BudgetEntity> findByFamilyIdOrderByPeriodStartDesc(String familyId);
    Optional<BudgetEntity> findByFamilyIdAndPeriodTypeAndPeriodStart(
        String familyId, String periodType, String periodStart);
}
