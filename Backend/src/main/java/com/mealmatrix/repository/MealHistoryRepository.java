package com.mealmatrix.repository;

import com.mealmatrix.entity.MealHistoryEntity;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;

public interface MealHistoryRepository extends JpaRepository<MealHistoryEntity, String> {
    List<MealHistoryEntity> findByFamilyIdOrderByCookedDateDesc(String familyId);
}
