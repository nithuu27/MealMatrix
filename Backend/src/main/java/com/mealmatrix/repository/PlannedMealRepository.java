package com.mealmatrix.repository;

import com.mealmatrix.entity.PlannedMealEntity;
import java.util.List;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;

public interface PlannedMealRepository extends JpaRepository<PlannedMealEntity, String> {
    List<PlannedMealEntity> findByWeeklyPlanIdOrderByDayIndexAsc(String weeklyPlanId);
    Optional<PlannedMealEntity> findByWeeklyPlanIdAndDayIndexAndMealSlot(
        String weeklyPlanId, int dayIndex, String mealSlot);
    boolean existsByRecipeId(String recipeId);
}
