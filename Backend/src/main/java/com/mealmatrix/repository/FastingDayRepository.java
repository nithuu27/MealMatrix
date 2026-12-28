package com.mealmatrix.repository;

import com.mealmatrix.entity.FastingDayEntity;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;

public interface FastingDayRepository extends JpaRepository<FastingDayEntity, String> {
    List<FastingDayEntity> findByFamilyIdOrderByFastDateAsc(String familyId);
}
