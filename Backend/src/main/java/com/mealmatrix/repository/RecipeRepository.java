package com.mealmatrix.repository;

import com.mealmatrix.entity.RecipeEntity;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;

public interface RecipeRepository extends JpaRepository<RecipeEntity, String> {
    List<RecipeEntity> findByFamilyIdOrderByTitleEnAsc(String familyId);
    List<RecipeEntity> findByFamilyIdAndFavoriteTrue(String familyId);
}
