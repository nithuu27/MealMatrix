package com.mealmatrix.repository;

import com.mealmatrix.entity.UserSettingEntity;
import org.springframework.data.jpa.repository.JpaRepository;

public interface UserSettingRepository extends JpaRepository<UserSettingEntity, String> {}
