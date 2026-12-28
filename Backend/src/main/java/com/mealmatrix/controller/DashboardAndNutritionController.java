package com.mealmatrix.controller;

import com.mealmatrix.entity.*;
import com.mealmatrix.exception.ApiException;
import com.mealmatrix.repository.*;
import com.mealmatrix.service.FamilyService;
import java.time.Instant;
import java.util.*;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.Authentication;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;

/**
 * Aggregated real-database endpoints for Dashboard summaries, scaled weekly
 * Nutrition totals, and Recipe Favorites (strictly family-isolated).
 */
@RestController
@RequestMapping("/api/families/{familyId}")
public class DashboardAndNutritionController {
    private final FamilyService familyService;
    private final FamilyMemberProfileRepository memberRepo;
    private final RecipeRepository recipeRepo;
    private final WeeklyPlanRepository planRepo;
    private final PlannedMealRepository mealRepo;
    private final ShoppingItemRepository shoppingRepo;
    private final BudgetRepository budgetRepo;
    private final ExpenseRepository expenseRepo;
    private final FestivalRepository festivalRepo;
    private final LeftoverRepository leftoverRepo;

    public DashboardAndNutritionController(
        FamilyService familyService,
        FamilyMemberProfileRepository memberRepo,
        RecipeRepository recipeRepo,
        WeeklyPlanRepository planRepo,
        PlannedMealRepository mealRepo,
        ShoppingItemRepository shoppingRepo,
        BudgetRepository budgetRepo,
        ExpenseRepository expenseRepo,
        FestivalRepository festivalRepo,
        LeftoverRepository leftoverRepo
    ) {
        this.familyService = familyService;
        this.memberRepo = memberRepo;
        this.recipeRepo = recipeRepo;
        this.planRepo = planRepo;
        this.mealRepo = mealRepo;
        this.shoppingRepo = shoppingRepo;
        this.budgetRepo = budgetRepo;
        this.expenseRepo = expenseRepo;
        this.festivalRepo = festivalRepo;
        this.leftoverRepo = leftoverRepo;
    }

    @GetMapping("/dashboard/summary")
    public Map<String, Object> dashboardSummary(Authentication auth, @PathVariable String familyId) {
        familyService.requireMembership(familyId, auth.getName());

        int memberCount = memberRepo.findByFamilyId(familyId).size();
        List<RecipeEntity> recipes = recipeRepo.findByFamilyIdOrderByTitleEnAsc(familyId);
        long favoriteCount = recipes.stream().filter(r -> r.favorite).count();

        List<WeeklyPlanEntity> plans = planRepo.findByFamilyIdOrderByWeekStartDateDesc(familyId);
        int plannedMeals = 0;
        int shoppingTotal = 0;
        int shoppingPending = 0;
        String activePlanId = null;
        if (!plans.isEmpty()) {
            activePlanId = plans.get(0).id;
            plannedMeals = mealRepo.findByWeeklyPlanIdOrderByDayIndexAsc(activePlanId).size();
            List<ShoppingItemEntity> items = shoppingRepo.findByWeeklyPlanIdOrderByCategoryAsc(activePlanId);
            shoppingTotal = items.size();
            shoppingPending = (int) items.stream().filter(i -> !i.checked).count();
        }

        List<BudgetEntity> budgets = budgetRepo.findByFamilyIdOrderByPeriodStartDesc(familyId);
        int budgetLimitMinor = budgets.isEmpty() ? 0 : budgets.get(0).limitMinor;
        int totalSpentMinor = expenseRepo.findByFamilyIdOrderByPurchaseDateDesc(familyId)
            .stream().mapToInt(e -> e.amountMinor).sum();
        int remainingMinor = Math.max(0, budgetLimitMinor - totalSpentMinor);

        int festivalsCount = festivalRepo.findByFamilyIdOrderByEventDateAsc(familyId).size();
        long activeLeftovers = leftoverRepo.findByFamilyIdOrderByPreparedDateDesc(familyId)
            .stream().filter(l -> "available".equalsIgnoreCase(l.status)).count();

        Map<String, Object> out = new LinkedHashMap<>();
        out.put("familyId", familyId);
        out.put("familyMembers", memberCount);
        out.put("recipeCount", recipes.size());
        out.put("favoriteCount", favoriteCount);
        out.put("activePlanId", activePlanId);
        out.put("plannedMeals", plannedMeals);
        out.put("shoppingTotal", shoppingTotal);
        out.put("shoppingPending", shoppingPending);
        out.put("budgetLimitMinor", budgetLimitMinor);
        out.put("totalSpentMinor", totalSpentMinor);
        out.put("remainingBudgetMinor", remainingMinor);
        out.put("festivalsCount", festivalsCount);
        out.put("activeLeftovers", activeLeftovers);
        return out;
    }

    @GetMapping("/weekly-plans/{planId}/nutrition")
    public Map<String, Object> weeklyNutritionSummary(
        Authentication auth,
        @PathVariable String familyId,
        @PathVariable String planId
    ) {
        familyService.requireMembership(familyId, auth.getName());
        WeeklyPlanEntity plan = planRepo.findById(planId)
            .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Weekly plan not found."));
        if (!familyId.equals(plan.familyId)) {
            throw new ApiException(HttpStatus.FORBIDDEN, "Plan belongs to another family.");
        }

        List<PlannedMealEntity> meals = mealRepo.findByWeeklyPlanIdOrderByDayIndexAsc(planId);
        Map<String, RecipeEntity> recipeMap = new HashMap<>();
        for (RecipeEntity r : recipeRepo.findByFamilyIdOrderByTitleEnAsc(familyId)) {
            recipeMap.put(r.id, r);
        }

        double totalCalories = 0;
        double totalProtein = 0;
        double totalCarbs = 0;
        double totalFat = 0;
        double totalFiber = 0;
        int missingNutritionCount = 0;

        for (PlannedMealEntity m : meals) {
            RecipeEntity r = recipeMap.get(m.recipeId);
            if (r == null || r.calories <= 0) {
                missingNutritionCount++;
                continue;
            }
            double scale = Math.max(1, m.servings) / (double) Math.max(1, r.servings);
            totalCalories += r.calories * scale;
            totalProtein += r.proteinG * scale;
            totalCarbs += r.carbsG * scale;
            totalFat += r.fatG * scale;
            totalFiber += r.fiberG * scale;
        }

        Map<String, Object> out = new LinkedHashMap<>();
        out.put("planId", planId);
        out.put("mealsCount", meals.size());
        out.put("missingNutritionCount", missingNutritionCount);
        out.put("calories", Math.round(totalCalories));
        out.put("proteinG", round1(totalProtein));
        out.put("carbsG", round1(totalCarbs));
        out.put("fatG", round1(totalFat));
        out.put("fiberG", round1(totalFiber));
        return out;
    }

    @GetMapping("/favorites")
    public List<RecipeEntity> listFavorites(Authentication auth, @PathVariable String familyId) {
        familyService.requireMembership(familyId, auth.getName());
        return recipeRepo.findByFamilyIdAndFavoriteTrue(familyId);
    }

    @PostMapping("/favorites/{recipeId}")
    @Transactional
    public RecipeEntity setFavorite(
        Authentication auth,
        @PathVariable String familyId,
        @PathVariable String recipeId,
        @RequestParam(defaultValue = "true") boolean favorite
    ) {
        familyService.requireMembership(familyId, auth.getName());
        RecipeEntity r = recipeRepo.findById(recipeId)
            .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Recipe not found."));
        if (!familyId.equals(r.familyId)) {
            throw new ApiException(HttpStatus.FORBIDDEN, "Recipe belongs to another family.");
        }
        r.favorite = favorite;
        r.updatedAt = Instant.now();
        return recipeRepo.save(r);
    }

    private static double round1(double value) {
        return Math.round(value * 10.0) / 10.0;
    }
}
