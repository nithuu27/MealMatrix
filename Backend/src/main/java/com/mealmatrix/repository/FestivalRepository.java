package com.mealmatrix.repository;

import com.mealmatrix.entity.FestivalEntity;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;

public interface FestivalRepository extends JpaRepository<FestivalEntity, String> {
    List<FestivalEntity> findByFamilyIdOrderByEventDateAsc(String familyId);
}
