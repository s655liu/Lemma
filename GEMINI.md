# Lemma — Lock Screen Math App Spec & Architecture

## 1. Overview
An app that surfaces bite-sized math problems on the user's lock screen, similar to vocabulary-word lockscreen learning apps. The goal is to create low-friction, high-frequency learning moments by surfacing a new problem each time the user glances at their phone.

## 2. Core Concept
- Surface math problems on the phone lock screen with customizable refresh intervals and subject tracks.
- Interactive Lock Screen widget (iOS 17+ `AppIntent` / Android Notification RemoteViews) allowing 1-tap answer reveal or multiple-choice interaction directly on keyguard without opening the main app.
- Multi-step preference onboarding (Level → Category → Subject → Refresh Cadence) with **High School** as default.
- User can track progress, review mistake logs, toggle lockscreen display, and adjust settings in the main app.

## 3. Product Decisions & User Settings

| Decision | Options & Defaults |
|---|---|
| **Refresh Interval** | User-configurable in Settings. **Minimum**: 3–6 hours (battery budget compliance). **Defaults**: 12 hours or 24 hours (1 or 2 problems per day). Custom options: 3h, 6h, 12h (Default), 24h. |
| **Lock Screen Display Toggle** | Enable or disable showing widget content on phone keyguard. When OFF, displays a clean paused widget state with 1-tap re-enable action. |
| **Curriculum & Levels** | **High School & Exams (Default)**: SAT/ACT Math, IB Math (AA / AI), AP Calculus (AB/BC), **High School Math Competitions (AMC 8/10/12, AIME)**.<br>**University Courses**: Calculus (Derivatives, Integrals), Linear Algebra, Differential Equations, Discrete Math, **University Math Competitions (Putnam, IMC)**.<br>**Foundations**: Mental Math Drills, Arithmetic Shortcuts, Percentages, Fractions. |
| **Notifications & Quiet Hours** | **Push Notifications**: Daily problem reminders.<br>**Quiet Hours**: Pause lockscreen widget updates between 10 PM and 7 AM. |
| **Interaction Model** | **Passive**: Glance & mental solve.<br>**Interactive (iOS 17+)**: 1-tap "Reveal Answer & Step" toggle or multiple-choice options right on keyguard via `AppIntent`. |
| **Diagram Support** | Supports **SVG Inline Vector Diagrams** and vector image assets for geometry figures, coordinate graphs, conic sections, and matrices directly inside keyguard widgets. |
| **Progression** | Procedural pattern generation with spaced repetition based on concept accuracy & speed. |

## 4. Platform Architecture & Storage Mechanics

### iOS
- **WidgetKit + AppIntent (iOS 17+)**: Primary framework for Lock Screen widgets (Inline, Circular, Rectangular). Enables direct tap interactions on keyguard.
- **App Groups (`group.com.lemma.app`)**: Shared container between main app and widget extension (`UserDefaults` suite / SwiftData container).
- **TimelineProvider & Pre-computed Queue**: The main app generates a 48-hour queue of upcoming problems into the App Group container. The `TimelineProvider` schedules widget entries based on the user's refresh setting (3h, 6h, 12h, 24h).
- **Math Rendering Engine**:
  - *Basic / Standard Math*: Formatted natively using SwiftUI text and stack layouts.
  - *Advanced Math & Diagrams*: Rendered via SVG inline vector paths or high-DPI images stored in the App Group and displayed as `Image` assets in WidgetKit.

### Android
- **Glance API & Lock Screen Widgets**: Supported on Android 15 keyguard and OEM lockscreens (e.g. Samsung Good Lock).
- **Ongoing Interactive Notification**: Uses `NotificationCompat` with custom `RemoteViews` and notification action buttons (`Reveal Answer`, `Choice A/B/C`) as a fallback lockscreen mechanism across all Android versions.

## 5. Content Engine (Hybrid Architecture)

1. **Pre-Authored JSON Problem Banks**:
   - Curated exam questions for **SAT/ACT** ([sat_math.json](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Lemma/src/data/problems/sat_math.json)), **IB Math** ([ib_math.json](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Lemma/src/data/problems/ib_math.json)), **AP Calculus** ([ap_calculus.json](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Lemma/src/data/problems/ap_calculus.json)), **University Math** ([uni_math.json](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Lemma/src/data/problems/uni_math.json)), and **Math Competitions** ([competition_math.json](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Lemma/src/data/problems/competition_math.json)).
2. **Parametric Procedural Generation**:
   - Algorithmic problem generation in [proceduralEngine.js](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Lemma/src/engine/proceduralEngine.js) for infinite drills and parameter mutation in spaced repetition.

## 6. Project Implementation & Tech Stack

- **Interactive Prototype & Simulator**: React 19 + Vite + High-Contrast Black & White Monochrome Design System + SVG Diagram Renderer.
- **State Persistence**: `localStorage` (Web Simulator) / `UserDefaults(suiteName: "group.com.lemma.app")` (iOS).
- **Native iOS Source**:
  - [LemmaApp.swift](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Lemma/ios/LemmaApp/LemmaApp.swift): Main SwiftUI App.
  - [AppGroupStore.swift](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Lemma/ios/Shared/AppGroupStore.swift): Shared App Group interface.
  - [LemmaWidget.swift](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Lemma/ios/LemmaWidget/LemmaWidget.swift): Native WidgetKit extension.

## 7. Status & Rollout Plan
- [x] **Phase 1**: Interactive Lock Screen Widget simulator (`AppIntent` keyguard mechanics), 4-step onboarding setup flow (High School default), hybrid problem engine (JSON + Procedural), Black & White design system, full preference settings (3h-24h cadence, Display toggle, Notifications, Quiet Hours), **Diagram Support (SVG)**, and **High School (AMC/AIME) & University (Putnam/IMC) Math Competition Tracks**.
- [ ] **Phase 2**: Firebase / Supabase cloud sync for dynamic over-the-air problem set updates & user analytics.
- [ ] **Phase 3**: Native Android support via Glance API & Keyguard Notification cards.
