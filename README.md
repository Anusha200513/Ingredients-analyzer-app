# Ingredients Analyzer

An AI-powered Flutter application that analyzes packaged food ingredients and nutrition labels to provide users with detailed health insights, nutritional breakdowns, ingredient explanations, and personalized recommendations.

The application combines **Flutter**, **Azure OpenAI**, **Node.js**, and **Supabase** to create an end-to-end intelligent nutrition analysis platform capable of extracting information from food labels and transforming it into meaningful health insights.

---

## Overview

Understanding food labels can be difficult for everyday consumers. Ingredients often contain unfamiliar chemical names, preservatives, additives, and hidden nutritional concerns that are not immediately obvious.

Ingredients Analyzer simplifies this process by allowing users to scan food packaging and receive an AI-generated report explaining:

* Overall healthiness of the product
* Ingredient quality
* Nutrition facts
* Harmful additives
* Label purity
* Personalized recommendations
* Scientific explanations for each ingredient

The project demonstrates the integration of mobile development, backend engineering, cloud services, authentication, and Generative AI into a production-style application.

---

## Key Features

### AI-Powered Ingredient Analysis

Uses Azure OpenAI to perform intelligent analysis of food ingredients and nutrition labels.

The AI engine:

* Identifies ingredients
* Detects preservatives and additives
* Explains ingredient functions
* Highlights potential health concerns
* Generates consumer-friendly summaries
* Provides personalized recommendations

---

### Multi-Image Food Label Scanning

Supports simultaneous scanning of:

* Ingredient list
* Nutrition facts label

Both images are processed together to generate a comprehensive health report.

---

### Nutrition Analysis

Displays:

* Calories
* Protein
* Carbohydrates
* Sugar
* Added Sugar
* Total Fat
* Saturated Fat
* Trans Fat
* Dietary Fiber
* Sodium
* Cholesterol
* Vitamins
* Minerals

Supports both:

* Per Serving
* Per 100g

views.

---

### Health Scoring System

Each product receives:

* Overall Health Score
* Label Purity Score

The scoring model evaluates nutritional balance, ingredient quality, processing level, additives, and preservatives.

---

### Ingredient-Level Insights

Each ingredient includes:

* Health impact
* Functional purpose
* Scientific explanation
* Risk assessment
* AI-generated description

---

### Analysis History

Automatically stores every completed scan, allowing users to:

* View previous analyses
* Revisit recommendations
* Compare products over time

---

### Authentication

Secure authentication powered by Supabase.

Supports:

* Email Sign Up
* Login
* Session Persistence
* Password Recovery

---

### Subscription & Usage Management

Implements a subscription-based scan model with:

* Usage tracking
* Monthly scan reset
* Premium feature support

using Supabase Edge Functions.

---

### Modern Mobile Experience

The application includes:

* Responsive Flutter UI
* Smooth animations
* Clean design
* Fast navigation
* Optimistic UI updates
* Image-based sharing of analysis reports

---

## Technology Stack

### Mobile

* Flutter
* Dart

### Backend

* Node.js
* Express.js

### AI

* Azure OpenAI

### Database & Cloud

* Supabase
* PostgreSQL
* Supabase Authentication
* Supabase Edge Functions

### Storage

* Supabase Storage

---

## System Architecture

```text
Flutter Mobile App
        │
        │
        ▼
Node.js Backend API
        │
        ├──────── Azure OpenAI
        │
        └──────── Supabase
                  │
                  ├── Authentication
                  ├── Database
                  ├── Storage
                  └── Edge Functions
```

---

## Project Structure

```text
Ingredients-Analyzer
│
├── lib/                 Flutter application
├── assets/              Images & resources
├── backend_api/         Node.js backend
├── supabase/            Database & edge functions
├── android/
├── ios/
└── README.md
```

---

## Installation

### Prerequisites

* Flutter 3.0+
* Dart SDK
* Node.js 16+
* Supabase Project
* Azure OpenAI Deployment

---

### Backend Setup

```bash
cd backend_api
npm install
```

Create a `.env` file:

```env
AZURE_ENDPOINT=YOUR_ENDPOINT
AZURE_API_KEY=YOUR_API_KEY
AZURE_MODEL_NAME=YOUR_MODEL
```

Run the backend:

```bash
node server.js
```

---

### Flutter Setup

Install dependencies:

```bash
flutter pub get
```

Configure your development API endpoint inside:

```text
lib/config/constants.dart
```

Configure Supabase credentials inside:

```text
lib/main.dart
```

Run the application:

```bash
flutter run
```

---

## Skills Demonstrated

This project demonstrates practical experience with:

* Cross-platform mobile development
* REST API integration
* Cloud backend development
* Authentication systems
* Database design
* AI application development
* Prompt engineering
* OCR-based image workflows
* Secure environment configuration
* State management
* Production-style architecture
* Asynchronous programming

---

## Future Improvements

Potential enhancements include:

* Barcode scanning
* Product comparison
* Personalized dietary recommendations
* Allergy detection
* Offline caching
* Meal tracking
* Wearable integration
* Multi-language support
* Nutrition trend analytics

---

## About This Project

This project was developed as part of my AI and Mobile Application development work to explore how Generative AI can simplify nutrition analysis for everyday users.

The application combines mobile engineering, cloud infrastructure, and modern AI services to deliver an intelligent, scalable, and user-friendly food analysis experience.
