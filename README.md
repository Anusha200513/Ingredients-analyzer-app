# Ingredients Analyzer - AI-Powered Nutrition Analysis

A sophisticated Flutter mobile application that leverages AI to perform in-depth analysis of food ingredients and nutrition labels. The app provides users with detailed health assessments, scoring, and personalized recommendations, all wrapped in a clean, modern, and responsive user interface.

This project integrates a Flutter frontend with a Node.js backend and utilizes Supabase for user authentication, data storage, and backend services.

## 🚀 Core Features

- 📸 **Multi-Image Analysis**: Capture both ingredient lists and nutrition labels in a single analysis for comprehensive results.
- 🤖 **Advanced AI Analysis Engine**: Employs a sophisticated Azure OpenAI model via a Node.js backend to perform high-precision, hierarchical analysis of nutrition labels, now with improved extraction for complex nutrients like **cholesterol** and **dietary fiber**.
- 🔐 **Secure User Authentication**: Full email/password authentication and user management powered by Supabase Auth.
- ☁️ **Cloud Data Storage**: Seamlessly saves user analysis history, favorites, and subscription status using Supabase Database.
- 🔄 **Subscription & Usage Tracking**: Implements a robust subscription model with scan usage tracking and monthly resets via Supabase Edge Functions.
- ✨ **Automatic & Reliable History**: Analyses are **automatically saved** after every scan, ensuring a reliable and complete history. No manual save needed.
- 📊 **Advanced Health Scoring**: Provides a dual-score system, including an overall health score and a label purity score, for a nuanced assessment.
- 🏷️ **Detailed Ingredient Breakdown**: Offers analysis of individual ingredients with health impact ratings and scientific explanations.
- 📈 **Hierarchical Nutrition Facts**: Displays a clear, professionally formatted nutrition table with an easy-to-use toggle for "per serving" and "per 100g" views, along with daily value information and proper hierarchical grouping (e.g., Total Fat > Saturated Fat).
- 📤 **Image-Based Sharing**: Share analysis results as beautifully designed, shareable summary cards.
- 🎨 **Streamlined UI/UX**: Features a clean, modern interface with a simplified, read-only data display, smooth animations, and optimistic UI updates for an exceptional user experience.

## 🛠️ Project Setup & Installation

Follow these instructions to get the project up and running for development and testing.

### Prerequisites

- **Flutter**: Version 3.0+
- **Node.js**: Version 16+ (for the backend API)
- **IDE**: Android Studio / VS Code / Xcode
- **Supabase Account**: For database, auth, and edge functions.
- **Azure OpenAI Account**: For the analysis API.

### 1. Backend API Setup

The backend is a Node.js server located in the `backend_api` directory.

1.  **Navigate to the backend directory:**

    ```bash
    cd backend_api
    ```

2.  **Install dependencies:**

    ```bash
    npm install
    ```

3.  **Create an environment file:**
    Create a `.env` file in the `backend_api` directory and add your Azure credentials:

    ```env
    # .env
    AZURE_ENDPOINT="YOUR_AZURE_OPENAI_ENDPOINT"
    AZURE_API_KEY="YOUR_AZURE_OPENAI_API_KEY"
    AZURE_MODEL_NAME="o3" # Or your deployed model name
    ```

4.  **Run the backend server:**
    ```bash
    node server.js
    ```
    The server will start on port `3000`.

### 2. Flutter App Setup

1.  **Install Flutter dependencies:**
    From the project root directory, run:

```bash
flutter pub get
```

2.  **Configure API Endpoint:**
    Open `lib/config/constants.dart` and ensure the `_developmentBaseUrl` variable points to your computer's local network IP address where the backend server is running. This is necessary for a physical mobile device to connect to the server.

    Example:

```dart
 // lib/config/constants.dart
 class ApiConfig {
  // ...
  // Replace with your computer's local IP address
  static const String _developmentBaseUrl = 'http://192.168.1.104:3000';
   // ...
 }
```

3.  **Configure Supabase:**
    Open `lib/main.dart` and update the `Supabase.initialize` call with your project's URL and anonymous key.

```dart
// lib/main.dart
await Supabase.initialize(
url: 'YOUR_SUPABASE_URL',
anonKey: 'YOUR_SUPABASE_ANON_KEY',
);
```

4.  **Run the app:**
    Connect a device or simulator and run the app from your IDE, or use the command line:

```

```
