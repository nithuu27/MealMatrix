package com.mealmatrix.controller;

import com.mealmatrix.entity.*;
import com.mealmatrix.exception.ApiException;
import com.mealmatrix.repository.*;
import com.mealmatrix.service.FamilyService;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.Authentication;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;

/**
 * Family-isolated REST endpoints for recipes, weekly plans, meals, history,
 * shopping lists, budgets, expenses, festivals, fasting, leftovers, and
 * notifications.
 */
@RestController
@RequestMapping("/api")
public class PlanningController {
    private final FamilyService familyService;
    private final RecipeRepository recipeRepo;
    private final WeeklyPlanRepository planRepo;
    private final PlannedMealRepository mealRepo;
    private final MealHistoryRepository historyRepo;
    private final ShoppingItemRepository shoppingRepo;
    private final BudgetRepository budgetRepo;
    private final ExpenseRepository expenseRepo;
    private final FestivalRepository festivalRepo;
    private final FastingDayRepository fastingRepo;
    private final LeftoverRepository leftoverRepo;
    private final NotificationRepository notifRepo;

    public PlanningController(
        FamilyService familyService,
        RecipeRepository recipeRepo,
        WeeklyPlanRepository planRepo,
        PlannedMealRepository mealRepo,
        MealHistoryRepository historyRepo,
        ShoppingItemRepository shoppingRepo,
        BudgetRepository budgetRepo,
        ExpenseRepository expenseRepo,
        FestivalRepository festivalRepo,
        FastingDayRepository fastingRepo,
        LeftoverRepository leftoverRepo,
        NotificationRepository notifRepo
    ) {
        this.familyService = familyService;
        this.recipeRepo = recipeRepo;
        this.planRepo = planRepo;
        this.mealRepo = mealRepo;
        this.historyRepo = historyRepo;
        this.shoppingRepo = shoppingRepo;
        this.budgetRepo = budgetRepo;
        this.expenseRepo = expenseRepo;
        this.festivalRepo = festivalRepo;
        this.fastingRepo = fastingRepo;
        this.leftoverRepo = leftoverRepo;
        this.notifRepo = notifRepo;
    }

    // ── Recipes ──────────────────────────────────────────────────────────────
    @GetMapping("/families/{familyId}/recipes")
    public List<RecipeEntity> listRecipes(Authentication auth, @PathVariable String familyId) {
        familyService.requireMembership(familyId, auth.getName());
        return recipeRepo.findByFamilyIdOrderByTitleEnAsc(familyId);
    }

    @PostMapping("/families/{familyId}/recipes")
    @Transactional
    public RecipeEntity saveRecipe(
        Authentication auth,
        @PathVariable String familyId,
        @RequestBody RecipeEntity body
    ) {
        familyService.requireMembership(familyId, auth.getName());
        if (body.id == null || body.id.isBlank()) {
            body.id = UUID.randomUUID().toString();
            body.createdAt = Instant.now();
        }
        body.familyId = familyId;
        body.updatedAt = Instant.now();
        return recipeRepo.save(body);
    }

    @DeleteMapping("/families/{familyId}/recipes/{recipeId}")
    @Transactional
    public Map<String, Object> deleteRecipe(
        Authentication auth,
        @PathVariable String familyId,
        @PathVariable String recipeId
    ) {
        familyService.requireMembership(familyId, auth.getName());
        RecipeEntity r = recipeRepo.findById(recipeId)
            .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Recipe not found."));
        if (!familyId.equals(r.familyId)) {
            throw new ApiException(HttpStatus.FORBIDDEN, "Recipe belongs to another family.");
        }
        if (mealRepo.existsByRecipeId(recipeId)) {
            throw new ApiException(HttpStatus.CONFLICT, "Recipe is assigned to a weekly plan.");
        }
        recipeRepo.delete(r);
        return Map.of("status", "deleted");
    }

    // ── Weekly Plans & Meals ─────────────────────────────────────────────────
    @GetMapping("/families/{familyId}/weekly-plans")
    public List<WeeklyPlanEntity> listPlans(Authentication auth, @PathVariable String familyId) {
        familyService.requireMembership(familyId, auth.getName());
        return planRepo.findByFamilyIdOrderByWeekStartDateDesc(familyId);
    }

    @PostMapping("/families/{familyId}/weekly-plans")
    @Transactional
    public WeeklyPlanEntity createOrGetPlan(
        Authentication auth,
        @PathVariable String familyId,
        @RequestBody WeeklyPlanEntity body
    ) {
        familyService.requireMembership(familyId, auth.getName());
        return planRepo.findByFamilyIdAndWeekStartDate(familyId, body.weekStartDate)
            .orElseGet(() -> {
                body.id = UUID.randomUUID().toString();
                body.familyId = familyId;
                body.createdAt = Instant.now();
                body.updatedAt = Instant.now();
                return planRepo.save(body);
            });
    }

    @GetMapping("/families/{familyId}/weekly-plans/{planId}/meals")
    public List<PlannedMealEntity> listMeals(
        Authentication auth,
        @PathVariable String familyId,
        @PathVariable String planId
    ) {
        requirePlanBelongsToFamily(familyId, planId, auth.getName());
        return mealRepo.findByWeeklyPlanIdOrderByDayIndexAsc(planId);
    }

    @PostMapping("/families/{familyId}/weekly-plans/{planId}/meals")
    @Transactional
    public PlannedMealEntity upsertMeal(
        Authentication auth,
        @PathVariable String familyId,
        @PathVariable String planId,
        @RequestBody PlannedMealEntity body
    ) {
        requirePlanBelongsToFamily(familyId, planId, auth.getName());
        PlannedMealEntity existing = mealRepo
            .findByWeeklyPlanIdAndDayIndexAndMealSlot(planId, body.dayIndex, body.mealSlot)
            .orElse(null);
        if (existing != null) {
            existing.recipeId = body.recipeId;
            existing.servings = Math.max(1, body.servings);
            existing.dayType = body.dayType == null ? "regular" : body.dayType;
            existing.locked = body.locked;
            existing.completed = body.completed;
            existing.updatedAt = Instant.now();
            return mealRepo.save(existing);
        }
        body.id = UUID.randomUUID().toString();
        body.weeklyPlanId = planId;
        body.servings = Math.max(1, body.servings);
        body.createdAt = Instant.now();
        body.updatedAt = Instant.now();
        return mealRepo.save(body);
    }

    @DeleteMapping("/families/{familyId}/weekly-plans/{planId}/meals/{mealId}")
    @Transactional
    public Map<String, Object> deleteMeal(
        Authentication auth,
        @PathVariable String familyId,
        @PathVariable String planId,
        @PathVariable String mealId
    ) {
        requirePlanBelongsToFamily(familyId, planId, auth.getName());
        PlannedMealEntity m = mealRepo.findById(mealId)
            .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Meal not found."));
        if (!planId.equals(m.weeklyPlanId)) {
            throw new ApiException(HttpStatus.FORBIDDEN, "Meal belongs to another plan.");
        }
        mealRepo.delete(m);
        return Map.of("status", "deleted");
    }

    @PostMapping("/families/{familyId}/history")
    public MealHistoryEntity addHistory(
        Authentication auth,
        @PathVariable String familyId,
        @RequestBody MealHistoryEntity body
    ) {
        familyService.requireMembership(familyId, auth.getName());
        body.id = UUID.randomUUID().toString();
        body.familyId = familyId;
        body.createdAt = Instant.now();
        return historyRepo.save(body);
    }

    @GetMapping("/families/{familyId}/history")
    public List<MealHistoryEntity> listHistory(Authentication auth, @PathVariable String familyId) {
        familyService.requireMembership(familyId, auth.getName());
        return historyRepo.findByFamilyIdOrderByCookedDateDesc(familyId);
    }

    // ── Shopping ─────────────────────────────────────────────────────────────
    @GetMapping("/families/{familyId}/weekly-plans/{planId}/shopping")
    public List<ShoppingItemEntity> listShopping(
        Authentication auth,
        @PathVariable String familyId,
        @PathVariable String planId
    ) {
        requirePlanBelongsToFamily(familyId, planId, auth.getName());
        return shoppingRepo.findByWeeklyPlanIdOrderByCategoryAsc(planId);
    }

    @PostMapping("/families/{familyId}/weekly-plans/{planId}/shopping")
    @Transactional
    public ShoppingItemEntity saveShoppingItem(
        Authentication auth,
        @PathVariable String familyId,
        @PathVariable String planId,
        @RequestBody ShoppingItemEntity body
    ) {
        requirePlanBelongsToFamily(familyId, planId, auth.getName());
        if (body.id == null || body.id.isBlank()) {
            body.id = UUID.randomUUID().toString();
            body.createdAt = Instant.now();
        }
        body.weeklyPlanId = planId;
        body.updatedAt = Instant.now();
        return shoppingRepo.save(body);
    }

    @DeleteMapping("/families/{familyId}/weekly-plans/{planId}/shopping/{itemId}")
    @Transactional
    public Map<String, Object> deleteShoppingItem(
        Authentication auth,
        @PathVariable String familyId,
        @PathVariable String planId,
        @PathVariable String itemId
    ) {
        requirePlanBelongsToFamily(familyId, planId, auth.getName());
        ShoppingItemEntity item = shoppingRepo.findById(itemId)
            .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Shopping item not found."));
        if (!planId.equals(item.weeklyPlanId)) {
            throw new ApiException(HttpStatus.FORBIDDEN, "Item belongs to another plan.");
        }
        shoppingRepo.delete(item);
        return Map.of("status", "deleted");
    }

    // ── Budget & Expenses ────────────────────────────────────────────────────
    @GetMapping("/families/{familyId}/budgets")
    public List<BudgetEntity> listBudgets(Authentication auth, @PathVariable String familyId) {
        familyService.requireMembership(familyId, auth.getName());
        return budgetRepo.findByFamilyIdOrderByPeriodStartDesc(familyId);
    }

    @PostMapping("/families/{familyId}/budgets")
    @Transactional
    public BudgetEntity saveBudget(
        Authentication auth,
        @PathVariable String familyId,
        @RequestBody BudgetEntity body
    ) {
        familyService.requireMembership(familyId, auth.getName());
        BudgetEntity existing = budgetRepo
            .findByFamilyIdAndPeriodTypeAndPeriodStart(familyId, body.periodType, body.periodStart)
            .orElse(null);
        if (existing != null) {
            existing.limitMinor = Math.max(0, body.limitMinor);
            existing.updatedAt = Instant.now();
            return budgetRepo.save(existing);
        }
        body.id = UUID.randomUUID().toString();
        body.familyId = familyId;
        body.createdAt = Instant.now();
        body.updatedAt = Instant.now();
        return budgetRepo.save(body);
    }

    @GetMapping("/families/{familyId}/expenses")
    public List<ExpenseEntity> listExpenses(Authentication auth, @PathVariable String familyId) {
        familyService.requireMembership(familyId, auth.getName());
        return expenseRepo.findByFamilyIdOrderByPurchaseDateDesc(familyId);
    }

    @PostMapping("/families/{familyId}/expenses")
    public ExpenseEntity addExpense(
        Authentication auth,
        @PathVariable String familyId,
        @RequestBody ExpenseEntity body
    ) {
        familyService.requireMembership(familyId, auth.getName());
        body.id = UUID.randomUUID().toString();
        body.familyId = familyId;
        body.createdAt = Instant.now();
        return expenseRepo.save(body);
    }

    @DeleteMapping("/families/{familyId}/budgets/{budgetId}")
    @Transactional
    public Map<String, Object> deleteBudget(
        Authentication auth,
        @PathVariable String familyId,
        @PathVariable String budgetId
    ) {
        familyService.requireMembership(familyId, auth.getName());
        BudgetEntity b = budgetRepo.findById(budgetId)
            .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Budget not found."));
        if (!familyId.equals(b.familyId)) {
            throw new ApiException(HttpStatus.FORBIDDEN, "Budget belongs to another family.");
        }
        budgetRepo.delete(b);
        return Map.of("status", "deleted");
    }

    @DeleteMapping("/families/{familyId}/expenses/{expenseId}")
    @Transactional
    public Map<String, Object> deleteExpense(
        Authentication auth,
        @PathVariable String familyId,
        @PathVariable String expenseId
    ) {
        familyService.requireMembership(familyId, auth.getName());
        ExpenseEntity e = expenseRepo.findById(expenseId)
            .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Expense not found."));
        if (!familyId.equals(e.familyId)) {
            throw new ApiException(HttpStatus.FORBIDDEN, "Expense belongs to another family.");
        }
        expenseRepo.delete(e);
        return Map.of("status", "deleted");
    }

    // ── Festivals & Fasting ──────────────────────────────────────────────────
    @GetMapping("/families/{familyId}/festivals")
    public List<FestivalEntity> listFestivals(Authentication auth, @PathVariable String familyId) {
        familyService.requireMembership(familyId, auth.getName());
        return festivalRepo.findByFamilyIdOrderByEventDateAsc(familyId);
    }

    @PostMapping("/families/{familyId}/festivals")
    public FestivalEntity addFestival(
        Authentication auth,
        @PathVariable String familyId,
        @RequestBody FestivalEntity body
    ) {
        familyService.requireMembership(familyId, auth.getName());
        body.id = UUID.randomUUID().toString();
        body.familyId = familyId;
        body.createdAt = Instant.now();
        return festivalRepo.save(body);
    }

    @GetMapping("/families/{familyId}/fasting-days")
    public List<FastingDayEntity> listFasting(Authentication auth, @PathVariable String familyId) {
        familyService.requireMembership(familyId, auth.getName());
        return fastingRepo.findByFamilyIdOrderByFastDateAsc(familyId);
    }

    @PostMapping("/families/{familyId}/fasting-days")
    public FastingDayEntity addFasting(
        Authentication auth,
        @PathVariable String familyId,
        @RequestBody FastingDayEntity body
    ) {
        familyService.requireMembership(familyId, auth.getName());
        body.id = UUID.randomUUID().toString();
        body.familyId = familyId;
        body.createdAt = Instant.now();
        return fastingRepo.save(body);
    }

    @DeleteMapping("/families/{familyId}/festivals/{festivalId}")
    @Transactional
    public Map<String, Object> deleteFestival(
        Authentication auth,
        @PathVariable String familyId,
        @PathVariable String festivalId
    ) {
        familyService.requireMembership(familyId, auth.getName());
        FestivalEntity f = festivalRepo.findById(festivalId)
            .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Festival not found."));
        if (!familyId.equals(f.familyId)) {
            throw new ApiException(HttpStatus.FORBIDDEN, "Festival belongs to another family.");
        }
        festivalRepo.delete(f);
        return Map.of("status", "deleted");
    }

    @DeleteMapping("/families/{familyId}/fasting-days/{fastingId}")
    @Transactional
    public Map<String, Object> deleteFasting(
        Authentication auth,
        @PathVariable String familyId,
        @PathVariable String fastingId
    ) {
        familyService.requireMembership(familyId, auth.getName());
        FastingDayEntity f = fastingRepo.findById(fastingId)
            .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Fasting day not found."));
        if (!familyId.equals(f.familyId)) {
            throw new ApiException(HttpStatus.FORBIDDEN, "Fasting day belongs to another family.");
        }
        fastingRepo.delete(f);
        return Map.of("status", "deleted");
    }

    // ── Leftovers & Notifications ────────────────────────────────────────────
    @GetMapping("/families/{familyId}/leftovers")
    public List<LeftoverEntity> listLeftovers(Authentication auth, @PathVariable String familyId) {
        familyService.requireMembership(familyId, auth.getName());
        return leftoverRepo.findByFamilyIdOrderByPreparedDateDesc(familyId);
    }

    @PostMapping("/families/{familyId}/leftovers")
    public LeftoverEntity saveLeftover(
        Authentication auth,
        @PathVariable String familyId,
        @RequestBody LeftoverEntity body
    ) {
        familyService.requireMembership(familyId, auth.getName());
        if (body.id == null || body.id.isBlank()) {
            body.id = UUID.randomUUID().toString();
            body.createdAt = Instant.now();
        }
        body.familyId = familyId;
        body.updatedAt = Instant.now();
        return leftoverRepo.save(body);
    }

    @DeleteMapping("/families/{familyId}/leftovers/{leftoverId}")
    @Transactional
    public Map<String, Object> deleteLeftover(
        Authentication auth,
        @PathVariable String familyId,
        @PathVariable String leftoverId
    ) {
        familyService.requireMembership(familyId, auth.getName());
        LeftoverEntity l = leftoverRepo.findById(leftoverId)
            .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Leftover not found."));
        if (!familyId.equals(l.familyId)) {
            throw new ApiException(HttpStatus.FORBIDDEN, "Leftover belongs to another family.");
        }
        leftoverRepo.delete(l);
        return Map.of("status", "deleted");
    }

    @GetMapping("/notifications")
    public List<NotificationEntity> myNotifications(Authentication auth) {
        return notifRepo.findByUserIdOrderByCreatedAtDesc(auth.getName());
    }

    @PostMapping("/notifications/{id}/read")
    public Map<String, Object> markRead(Authentication auth, @PathVariable String id) {
        NotificationEntity n = notifRepo.findById(id)
            .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Notification not found."));
        if (!auth.getName().equals(n.userId)) {
            throw new ApiException(HttpStatus.FORBIDDEN, "Not authorized.");
        }
        n.read = true;
        notifRepo.save(n);
        return Map.of("status", "read");
    }

    private void requirePlanBelongsToFamily(String familyId, String planId, String userId) {
        familyService.requireMembership(familyId, userId);
        WeeklyPlanEntity plan = planRepo.findById(planId)
            .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Weekly plan not found."));
        if (!familyId.equals(plan.familyId)) {
            throw new ApiException(HttpStatus.FORBIDDEN, "Plan belongs to another family.");
        }
    }
}
