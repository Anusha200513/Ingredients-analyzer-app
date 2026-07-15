# Full-Stack App Master Plan (with Supabase)

## Project Goal

To transform the local-only "Ingredients Analyzer" app into a full-stack, cloud-powered application. The final product will feature user accounts, cloud-synced history and favorites, a subscription model for monetization, and advanced sharing capabilities, all powered by a Supabase backend.

---

## Phase 1: The Foundation - Supabase Setup & Connection

**Goal:** Establish a successful connection between the Flutter app and the Supabase project.
**Key Technology:** `supabase_flutter` package.
**Detailed Steps:**
1.1. **Add Dependency:** Add the `supabase_flutter` package to the `pubspec.yaml` file and run `flutter pub get`.
1.2. **Initialize Client:** Modify the `main()` function in `lib/main.dart` to be `async`. It must call `WidgetsFlutterBinding.ensureInitialized()` first, then `await Supabase.initialize()` with the project URL and anon key before `runApp()`.
**Definition of Done:** The app compiles and runs without errors after the Supabase initialization code is added.

---

## Phase 2: The Gateway - User Authentication

**Goal:** Allow users to sign up for a new account, log in, and log out.
**Key Technologies:** Supabase Auth, `AuthGate` widget pattern.
**Detailed Steps:**
2.1. **Supabase Config:** In the Supabase Dashboard, under Authentication > Providers, ensure "Email" is enabled. Temporarily disable "Confirm email" for easier development.
2.2. **`AuthService`:** Create a new service at `lib/services/auth_service.dart`. This class will contain methods for `signUp`, `signIn`, and `signOut`, each calling the corresponding `Supabase.instance.client.auth` method.
2.3. **UI Screens:** Create two new screens: `lib/screens/login_screen.dart` and `lib/screens/signup_screen.dart`, with the necessary `TextFormField`s and buttons to call the `AuthService` methods.
2.4. **`AuthGate` Widget:** Create a new widget at `lib/widgets/auth_gate.dart`. This widget will use a `StreamBuilder` on `Supabase.instance.client.auth.onAuthStateChange` to determine if a user is logged in. If they are, it will show the `HomeScreen`; if not, it will show the `LoginScreen`.
2.5. **Update `main.dart`:** Change the `home` property of the `MaterialApp` to point to the `AuthGate` widget.
**Definition of Done:** Users can create an account and log in. The app correctly shows the login page or the home page based on the user's authentication state.

---

## Phase 3: The Brains - Upgrading the AI Analysis

**Goal:** Finalize the data structure we get from the AI before we save it to the cloud. This includes the dual Health/Purity scores.
**Key Technologies:** Node.js backend, updated AI Prompt.
**Detailed Steps:**
3.1. **Update AI Prompt:** In the `backend_api/prompts.js` file, update the `ANALYSIS_PROMPT` to include instructions for generating both the "Overall Health Score" and the "Comparative Purity Score" as previously designed.
3.2. **Update JSON Structure:** Ensure the JSON example in the prompt reflects the final, rich structure, including the `overallAssessment` and `comparativeAnalysis` objects.
3.3. **Update Flutter Models:** In `lib/models/health_analysis.dart`, refactor all Dart classes to perfectly match this new JSON structure. Use `json_serializable` and `@JsonKey` for null safety and default values.
3.4. **Generate Code:** Run `dart run build_runner build --delete-conflicting-outputs` to regenerate the `*.g.dart` files for the updated models.
**Definition of Done:** The app can perform an analysis and successfully parse the new, richer JSON response into the updated Flutter data models. The data is not yet saved to the cloud.

---

## Phase 4: The Memory - Cloud Database & History

**Goal:** Save and retrieve user analysis history from Supabase, replacing Hive completely.
**Key Technologies:** Supabase Database (Postgres), `jsonb` data type.
**Detailed Steps:**
4.1. **Database Schema:** In the Supabase SQL Editor, create the `profiles` and `analyses` tables using the provided SQL script. The `analyses` table will have a `user_id` foreign key and an `analysis_data` column of type `jsonb`.
4.2. **Create `DatabaseService`:** Create a new service `lib/services/database_service.dart`. This will replace the old `HistoryService`.
4.3. **Implement Service Methods:** Implement methods like `saveAnalysis(HealthAnalysis analysis)`, `getAnalyses()`, `deleteAnalysis(int id)`, and `toggleFavorite(int id, bool currentStatus)`. These methods will use `Supabase.instance.client.from('analyses')...` to perform `insert`, `select`, `update`, and `delete` operations. They must be user-specific, using the current user's ID in the queries.
4.4. **Remove Hive:** Once the new service is working, remove `hive`, `hive_flutter`, and `hive_generator` from `pubspec.yaml` and delete all Hive-related code (including model annotations and initialization in `main.dart`).
**Definition of Done:** A user's scan history is now saved to their cloud account and is fetched when they open the history screen. Data persists across sessions and devices.

---

## Phase 5: The Experience - Advanced UI

**Goal:** Build the interactive UI for viewing and managing history and favorites.
**Key Technologies:** `flutter_slidable`, `fuzzy` search package.
**Detailed Steps:**
5.1. **Create `HistoryScreen` & `FavoritesScreen`:** Build the UI for these two screens.
5.2. **Add Navigation:** Add the "History" and "Favorites" icon buttons to the `HomeScreen` `AppBar` and set up their routes in `main.dart`.
5.3. **Implement Swipe-to-Action:** On the `HistoryScreen` and `FavoritesScreen`, wrap the list items in the `Slidable` widget. Configure a right-swipe action to "Favorite/Unfavorite" and a left-swipe action to "Delete."
5.4. **Implement Fuzzy Search:** Add a search bar to the top of both screens. Use the `fuzzy` package to filter the displayed list in real-time as the user types.
**Definition of Done:** Users can view their history/favorites, swipe on items to manage them, and easily find past scans using the search bar.

---

## Phase 6: The Business - Subscription Model

**Goal:** Restrict the analysis feature to paying subscribers.
**Key Technologies:** `in_app_purchase` package, Supabase Edge Functions.
**Detailed Steps:**
6.1. **Store Setup (User's Task):** Set up subscription products (e.g., `pro_monthly`, `pro_yearly`) in Google Play Console and Apple App Store Connect.
6.2. **Database Schema Update:** `ALTER` the `public.profiles` table in Supabase to add `subscription_tier` and `subscription_expires_at` columns.
6.3. **Create Edge Function:** Plan and create a Supabase Edge Function (e.g., `verify-purchase`) to handle secure, server-side receipt validation with Google and Apple servers.
6.4. **Create `SubscriptionService`:** In Flutter, create a service to manage the purchase flow using the `in_app_purchase` package. After a successful purchase, this service will call the Supabase Edge Function.
6.5. **Build Paywall UI:** Create a `PaywallScreen` to show subscription options to non-pro users.
6.6. **Gate the Feature:** In `AnalysisProvider`, before running an analysis, check the user's subscription status using the `SubscriptionService`. If they are not subscribed, navigate them to the `PaywallScreen`.
**Definition of Done:** Non-subscribed users are shown a paywall when trying to use the analysis feature. Subscribed users have unlimited access.

---

## Phase 7: The Final Polish - Share Feature

**Goal:** Allow users to share a beautifully formatted summary image of their analysis.
**Key Technologies:** `screenshot`, `share_plus`, `path_provider` packages.
**Detailed Steps:**
7.1. **Add Dependencies:** Add the required packages to `pubspec.yaml`.
7.2. **Create `ShareableAnalysisCard` Widget:** Create a new widget that is not displayed on screen but is designed to be a clean, visual summary of an analysis, inspired by the reference image.
7.3. **Implement Share Logic:** In `AnalysisProvider`, create a `captureAndShareAnalysis` method that uses the `screenshot` package to capture the `ShareableAnalysisCard` as an image, saves it to a temporary file, and uses `share_plus` to open the native share dialog.
7.4. **Add Share Buttons:** Add `IconButton`s to the `ResultsScreen` and `SlidableAction`s to the history/favorites lists to trigger the share logic.
**Definition of Done:** Users can tap a "Share" button to generate a summary image and share it to other apps like WhatsApp, Instagram, etc.
