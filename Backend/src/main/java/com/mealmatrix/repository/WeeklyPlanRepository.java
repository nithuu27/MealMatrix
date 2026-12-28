package com.mealmatrix.repository;

import com.mealmatrix.entity.WeeklyPlanEntity;
import java.util.List;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;

public interface WeeklyPlanRepository extends JpaRepository<WeeklyPlanEntity, String> {
    List<WeeklyPlanEntity> findByFamilyIdOrderByWeekStartDateDesc(String familyId);
    Optional<WeeklyPlanEntity> findByFamilyIdAndWeekStartDate(String familyId, String weekStartDate);
}
