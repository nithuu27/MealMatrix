package com.mealmatrix.repository;

import com.mealmatrix.entity.LeftoverEntity;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;

public interface LeftoverRepository extends JpaRepository<LeftoverEntity, String> {
    List<LeftoverEntity> findByFamilyIdOrderByPreparedDateDesc(String familyId);
}
