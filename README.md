# PROJECT SUMMARY — MEALMATRIX

**Project Title:** *"MealMatrix: A Smart Family Meal Planning and Grocery Management System"*

---

## 1. Name of Developer
**Nithya** (Project Lead)

## 2. App Name
**MealMatrix**

- **Tagline:** *"Plan Together. Eat Better. Waste Less."*
- **Package ID:** `com.mealmatrix`
- **Version:** `1.0.0`

## 3. Domain
Food Technology / Smart Meal Planning / Family & Grocery Management

## 4. Features
- User Authentication (Registration, Login and Account Management)
- Family Management (Create a Family and Join Using a Shared Family Code)
- Home Dashboard (Meal Overview, Weekly Summary and Quick Actions)
- Weekly Meal Planner (Plan Breakfast, Lunch and Dinner for Seven Days)
- Smart Meal Suggestions (Generate and Customize Weekly Meal Plans)
- Food Preferences (Vegetarian, Non-Vegetarian, Allergies and Dislikes)
- Meal Customization (Replace Dishes and Avoid Repeated Meals)
- Nutrition Management (Nutritional Information and Meal Tracking)
- Automatic Shopping List (Generate Grocery Lists from Planned Meals)
- Grocery Management (View and Manage Shopping Items)
- Budget Management (Track Estimated Grocery and Meal Expenses)
- Amma Mode / Cooking Assistant (Step-by-Step Cooking Instructions)
- Cooking Timer (Start, Pause, Resume and Reset Cooking Timers)
- Festival & Fasting Meal Planning (Pongal, Deepavali, Navaratri and Other Occasions)
- Leftover Management (Reuse Leftover Ingredients and Reduce Food Waste)
- Favorites & Meal History (Save Favorite Meals and View Previous Plans)
- Language Support (Tamil and English)
- Settings & Data Management

## 5. Technologies Used
- **Frontend:** Flutter `3.50.4`, Dart, Material 3
- **Backend:** Java, Spring Boot
- **Database:** MySQL `8.0`
- **API Communication:** REST API, HTTP
- **Android Development:** Android SDK
- **Build & Dependency Management:** Gradle, Maven
- **Version Control:** Git and GitHub
- **Testing & Build:** Flutter Analyze, Flutter Test, Maven Tests, Android APK Release Build

## 6. Outcomes
- Simplifies daily and weekly family meal planning.
- Reduces the time spent deciding what to cook.
- Automatically generates grocery lists based on planned meals.
- Helps families monitor food expenses and manage budgets.
- Encourages healthier food choices through nutrition information.
- Reduces food wastage through leftover management.
- Enables family members to coordinate their food preferences.
- Provides step-by-step cooking assistance through Amma Mode.
- Delivers an Android application and Flutter Web application with backend integration.

## 7. Who Is the End User
- Families planning daily meals and managing household groceries.
- Homemakers and parents organizing family food preferences.
- Working professionals who want convenient weekly meal planning.
- Individuals interested in healthy eating and budget management.
- People looking to reduce food waste and organize their cooking routines.

## 8. App Flowchart (Short, Lettered)

```text
A. Open App
   ↓
B. Welcome / Splash Screen
   ↓
C. Login / Register
   - New User → Create Account
   - Existing User → Login
   ↓
D. Home Dashboard
   (Meal Overview, Weekly Summary and Quick Actions)
   ├──→ E. Family Management (Create Family / Join Using Family Code)
   ├──→ F. Food Preferences (Diet, Allergies and Dislikes)
   ├──→ G. Weekly Meal Planner (Breakfast, Lunch and Dinner)
   ├──→ H. Smart Meal Suggestions (Generate / Customize / Replace Meals)
   ├──→ I. Nutrition & Budget Management
   ├──→ J. Automatic Shopping List (Generate / Manage Groceries)
   ├──→ K. Amma Mode / Cooking Assistant (Instructions and Timers)
   ├──→ L. Festival & Fasting Meal Planning
   └──→ M. Leftover Management & Favorites
   ↓
N. Weekly Meal Plan Summary
   ↓
O. Save / Update Meal Plan
   ↓
P. End / Logout
```

---

## Project Links & Guides
- **Backend API & Setup:** [Backend/README.md](Backend/README.md)
- **Cloud Deployment Guide:** [docs/CLOUD_DEPLOYMENT_GUIDE.md](docs/CLOUD_DEPLOYMENT_GUIDE.md)
- **Two-Device Sync Test Plan:** [docs/STAGE4_TWO_DEVICE_SYNC_TEST.md](docs/STAGE4_TWO_DEVICE_SYNC_TEST.md)
- **APK Build Configurations:** [docs/APK_BUILD_CONFIGURATIONS.md](docs/APK_BUILD_CONFIGURATIONS.md)
