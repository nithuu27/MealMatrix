package com.mealmatrix.repository;

import com.mealmatrix.entity.ShoppingItemEntity;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;

public interface ShoppingItemRepository extends JpaRepository<ShoppingItemEntity, String> {
    List<ShoppingItemEntity> findByWeeklyPlanIdOrderByCategoryAsc(String weeklyPlanId);
}
