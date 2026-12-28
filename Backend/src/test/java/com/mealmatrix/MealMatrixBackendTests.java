package com.mealmatrix;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;

@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
class MealMatrixBackendTests {

    @Autowired
    private MockMvc mvc;

    @Autowired
    private ObjectMapper mapper;

    @Test
    void healthEndpointsRespondUp() throws Exception {
        mvc.perform(get("/api/health"))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.status").value("UP"));

        mvc.perform(get("/api/health/db"))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.status").value("UP"));
    }

    @Test
    void fullAuthJoinCodeIsolationAndLogoutFlow() throws Exception {
        // 1. Register first admin
        String adminPayload = """
            {"fullName":"Priya Raman","email":"priya@mealmatrix.test","countryCode":"+91","mobileNumber":"9876543210","password":"Kitchen#2026!"}
            """;
        MvcResult adminRes = mvc.perform(post("/api/auth/register-admin")
                .contentType(MediaType.APPLICATION_JSON).content(adminPayload))
            .andExpect(status().isCreated())
            .andExpect(jsonPath("$.user.role").value("ADMIN"))
            .andReturn();
        String adminToken = mapper.readTree(adminRes.getResponse().getContentAsString()).get("token").asText();

        // 2. Duplicate admin blocked
        mvc.perform(post("/api/auth/register-admin")
                .contentType(MediaType.APPLICATION_JSON).content(adminPayload.replace("priya", "other").replace("3210", "3219")))
            .andExpect(status().isConflict());

        // 3. Invalid password returns generic 401
        mvc.perform(post("/api/auth/login")
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"identifier\":\"priya@mealmatrix.test\",\"password\":\"WrongPassword#1\",\"rememberMe\":false}"))
            .andExpect(status().isUnauthorized())
            .andExpect(jsonPath("$.message").value("Invalid email/mobile number or password."));

        // 4. Create family & receive unique join code
        MvcResult famRes = mvc.perform(post("/api/families")
                .header("Authorization", "Bearer " + adminToken)
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"name\":\"Raman Family\",\"expectedMembers\":4,\"currencyCode\":\"INR\"}"))
            .andExpect(status().isCreated())
            .andExpect(jsonPath("$.joinCode").exists())
            .andReturn();
        JsonNode famJson = mapper.readTree(famRes.getResponse().getContentAsString());
        String familyId = famJson.get("family").get("id").asText();
        String joinCode = famJson.get("joinCode").asText();

        // 5. Register outsider -> cannot read Raman Family (403 Forbidden!)
        MvcResult outsiderRes = mvc.perform(post("/api/auth/register")
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"fullName\":\"Outsider\",\"email\":\"outsider@mealmatrix.test\",\"mobileNumber\":\"9000000001\",\"password\":\"OutSide#2026!\"}"))
            .andExpect(status().isCreated())
            .andReturn();
        String outsiderToken = mapper.readTree(outsiderRes.getResponse().getContentAsString()).get("token").asText();

        mvc.perform(get("/api/families/" + familyId + "/recipes")
                .header("Authorization", "Bearer " + outsiderToken))
            .andExpect(status().isForbidden());

        // 6. Second member registers and joins using joinCode -> allowed access!
        MvcResult memberRes = mvc.perform(post("/api/auth/register")
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"fullName\":\"Arun Raman\",\"email\":\"arun@mealmatrix.test\",\"mobileNumber\":\"9876543211\",\"password\":\"Family#2026!\"}"))
            .andExpect(status().isCreated())
            .andReturn();
        String memberToken = mapper.readTree(memberRes.getResponse().getContentAsString()).get("token").asText();

        mvc.perform(post("/api/families/join")
                .header("Authorization", "Bearer " + memberToken)
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"code\":\"" + joinCode + "\",\"displayName\":\"Arun\",\"relationship\":\"Spouse\"}"))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.family.id").value(familyId));

        // 7. Create recipe as admin -> member reads it
        MvcResult recipeRes = mvc.perform(post("/api/families/" + familyId + "/recipes")
                .header("Authorization", "Bearer " + adminToken)
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"titleEn\":\"Idli & Sambar\",\"mealSlot\":\"breakfast\",\"dietType\":\"Vegetarian\",\"servings\":4}"))
            .andExpect(status().isOk())
            .andReturn();
        String recipeId = mapper.readTree(recipeRes.getResponse().getContentAsString()).get("id").asText();

        mvc.perform(get("/api/families/" + familyId + "/recipes")
                .header("Authorization", "Bearer " + memberToken))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$[0].titleEn").value("Idli & Sambar"));

        // 8. Logout revokes JWT token immediately
        mvc.perform(post("/api/auth/logout")
                .header("Authorization", "Bearer " + memberToken))
            .andExpect(status().isOk());

        mvc.perform(get("/api/auth/me")
                .header("Authorization", "Bearer " + memberToken))
            .andExpect(status().isForbidden());

        // 9. Weekly plan, meal upsert, history, recipe delete guard (409 while assigned)
        MvcResult planRes = mvc.perform(post("/api/families/" + familyId + "/weekly-plans")
                .header("Authorization", "Bearer " + adminToken)
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"weekStartDate\":\"2026-12-28\",\"title\":\"Week of Dec 28\",\"budgetLimitMinor\":350000}"))
            .andExpect(status().isOk())
            .andReturn();
        String planId = mapper.readTree(planRes.getResponse().getContentAsString()).get("id").asText();

        mvc.perform(post("/api/families/" + familyId + "/weekly-plans/" + planId + "/meals")
                .header("Authorization", "Bearer " + adminToken)
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"dayIndex\":0,\"mealDate\":\"2026-12-28\",\"mealSlot\":\"breakfast\",\"recipeId\":\"" + recipeId + "\",\"servings\":4}"))
            .andExpect(status().isOk());

        mvc.perform(get("/api/families/" + familyId + "/weekly-plans/" + planId + "/meals")
                .header("Authorization", "Bearer " + adminToken))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$[0].recipeId").value(recipeId));

        mvc.perform(delete("/api/families/" + familyId + "/recipes/" + recipeId)
                .header("Authorization", "Bearer " + adminToken))
            .andExpect(status().isConflict());

        mvc.perform(post("/api/families/" + familyId + "/history")
                .header("Authorization", "Bearer " + adminToken)
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"recipeId\":\"" + recipeId + "\",\"cookedDate\":\"2026-12-28\",\"mealSlot\":\"breakfast\",\"servingsCooked\":4,\"rating\":5}"))
            .andExpect(status().isOk());

        mvc.perform(get("/api/families/" + familyId + "/history")
                .header("Authorization", "Bearer " + adminToken))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$[0].rating").value(5));

        // 10. Shopping list (plus outsider blocked with 403)
        mvc.perform(post("/api/families/" + familyId + "/weekly-plans/" + planId + "/shopping")
                .header("Authorization", "Bearer " + adminToken)
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"name\":\"Idli Rice\",\"quantity\":2.0,\"unit\":\"kg\",\"category\":\"grains\",\"estimatedCostMinor\":14000}"))
            .andExpect(status().isOk());

        mvc.perform(get("/api/families/" + familyId + "/weekly-plans/" + planId + "/shopping")
                .header("Authorization", "Bearer " + adminToken))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$[0].name").value("Idli Rice"));

        mvc.perform(get("/api/families/" + familyId + "/weekly-plans/" + planId + "/shopping")
                .header("Authorization", "Bearer " + outsiderToken))
            .andExpect(status().isForbidden());

        // 11. Budget & expenses
        mvc.perform(post("/api/families/" + familyId + "/budgets")
                .header("Authorization", "Bearer " + adminToken)
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"periodType\":\"monthly\",\"periodStart\":\"2026-12-01\",\"limitMinor\":1500000,\"currencyCode\":\"INR\"}"))
            .andExpect(status().isOk());

        mvc.perform(post("/api/families/" + familyId + "/expenses")
                .header("Authorization", "Bearer " + adminToken)
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"amountMinor\":42000,\"category\":\"groceries\",\"purchaseDate\":\"2026-12-27\",\"description\":\"Vegetables\"}"))
            .andExpect(status().isOk());

        mvc.perform(get("/api/families/" + familyId + "/budgets")
                .header("Authorization", "Bearer " + adminToken))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$[0].limitMinor").value(1500000));

        mvc.perform(get("/api/families/" + familyId + "/expenses")
                .header("Authorization", "Bearer " + adminToken))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$[0].description").value("Vegetables"));

        // 12. Festivals, fasting days, leftovers & notifications
        mvc.perform(post("/api/families/" + familyId + "/festivals")
                .header("Authorization", "Bearer " + adminToken)
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"nameEn\":\"Pongal\",\"eventDate\":\"2027-01-14\",\"preferredCuisine\":\"South Indian\"}"))
            .andExpect(status().isOk());

        mvc.perform(get("/api/families/" + familyId + "/festivals")
                .header("Authorization", "Bearer " + adminToken))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$[0].nameEn").value("Pongal"));

        mvc.perform(post("/api/families/" + familyId + "/fasting-days")
                .header("Authorization", "Bearer " + adminToken)
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"fastDate\":\"2027-01-10\",\"ruleType\":\"vegetarian_no_onion_garlic\",\"notes\":\"Ekadashi\"}"))
            .andExpect(status().isOk());

        mvc.perform(get("/api/families/" + familyId + "/fasting-days")
                .header("Authorization", "Bearer " + adminToken))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$[0].notes").value("Ekadashi"));

        mvc.perform(post("/api/families/" + familyId + "/leftovers")
                .header("Authorization", "Bearer " + adminToken)
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"dishName\":\"Sambar\",\"quantityLabel\":\"2 bowls\",\"preparedDate\":\"2026-12-27\",\"storageLocation\":\"Fridge\"}"))
            .andExpect(status().isOk());

        mvc.perform(get("/api/families/" + familyId + "/leftovers")
                .header("Authorization", "Bearer " + adminToken))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$[0].dishName").value("Sambar"));

        mvc.perform(get("/api/notifications")
                .header("Authorization", "Bearer " + adminToken))
            .andExpect(status().isOk());

        // 13. Stage 3 / V2: Dashboard summary, scaled nutrition, favorites, settings & DELETE guards
        mvc.perform(get("/api/families/" + familyId + "/dashboard/summary")
                .header("Authorization", "Bearer " + adminToken))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.recipeCount").value(1))
            .andExpect(jsonPath("$.plannedMeals").value(1))
            .andExpect(jsonPath("$.shoppingPending").value(1))
            .andExpect(jsonPath("$.budgetLimitMinor").value(1500000))
            .andExpect(jsonPath("$.totalSpentMinor").value(42000))
            .andExpect(jsonPath("$.remainingBudgetMinor").value(1458000))
            .andExpect(jsonPath("$.activeLeftovers").value(1));

        mvc.perform(get("/api/families/" + familyId + "/dashboard/summary")
                .header("Authorization", "Bearer " + outsiderToken))
            .andExpect(status().isForbidden());

        mvc.perform(get("/api/families/" + familyId + "/weekly-plans/" + planId + "/nutrition")
                .header("Authorization", "Bearer " + adminToken))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.mealsCount").value(1))
            .andExpect(jsonPath("$.missingNutritionCount").value(1));

        mvc.perform(post("/api/families/" + familyId + "/favorites/" + recipeId + "?favorite=true")
                .header("Authorization", "Bearer " + adminToken))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.favorite").value(true));

        mvc.perform(get("/api/families/" + familyId + "/favorites")
                .header("Authorization", "Bearer " + adminToken))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$[0].id").value(recipeId));

        mvc.perform(put("/api/settings")
                .header("Authorization", "Bearer " + adminToken)
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"languageCode\":\"ta\",\"themeMode\":\"dark\",\"notificationsEnabled\":true}"))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.languageCode").value("ta"))
            .andExpect(jsonPath("$.themeMode").value("dark"));

        mvc.perform(get("/api/settings")
                .header("Authorization", "Bearer " + adminToken))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.languageCode").value("ta"));
    }
}
