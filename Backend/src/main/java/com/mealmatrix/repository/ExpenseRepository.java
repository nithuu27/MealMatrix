package com.mealmatrix.repository;

import com.mealmatrix.entity.ExpenseEntity;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;

public interface ExpenseRepository extends JpaRepository<ExpenseEntity, String> {
    List<ExpenseEntity> findByFamilyIdOrderByPurchaseDateDesc(String familyId);
}
