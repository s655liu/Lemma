# Math Lock 🧮📱

An interactive mobile application and lock screen learning platform that surfaces bite-sized math problems on your phone keyguard — inspired by vocabulary lockscreen apps.

---

## 🌟 Key Features

* **Diagram Problems Support (SVG Vectors)**:
  * Renders inline clean SVG vector diagrams (geometry figures, triangles, coordinate graphs, conic sections, circle theorems) directly inside the keyguard widget.

* **High School & University Math Competition Tracks**:
  * **High School Math Competitions (AMC 8/10/12 & AIME)**: Geometry, number theory, combinatorics.
  * **University Math Competitions (Putnam & IMC)**: Abstract algebra, coordinate conics, advanced matrices, series.

* **Interactive Lock Screen Keyguard Simulator**:
  * Simulates iOS 17+ `AppIntent` & Android lockscreen keyguard mechanics.
  * **1-Tap Multiple Choice Buttons**: Solve math problems directly on the lock screen widget without unlocking your phone.
  * **1-Tap Reveal Answer & Step-by-Step Toggle**: Instant solution breakdown.
  * **Paused Widget State**: Clean lockscreen widget state when lockscreen display is turned off.

* **4-Step Onboarding Preference Setup**:
  1. **Level Selection**: Defaulted to **High School** (Options: *Foundations & Drills*, *High School & Exams*, *University & Higher Math*).
  2. **Curriculum Track**: SAT/ACT Prep, IB Math (AA/AI), AP Calculus, High School Competition (AMC/AIME), University Calculus, Linear Algebra, Discrete Math, University Competition (Putnam/IMC).
  3. **Target Topics**: Heart of Algebra, Quadratics, Derivatives, Geometry, Matrices, Logic.
  4. **Refresh Cadence**: Configurable refresh interval (3h, 6h, 12h [Default], 24h).

* **Hybrid Content Engine**:
  * **Pre-Authored JSON Banks**: Curated past paper problems in `src/data/problems/` ([sat_math.json](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Math%20Lock/src/data/problems/sat_math.json), [ib_math.json](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Math%20Lock/src/data/problems/ib_math.json), [uni_math.json](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Math%20Lock/src/data/problems/uni_math.json), [competition_math.json](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Math%20Lock/src/data/problems/competition_math.json)).
  * **Parametric Procedural Generator**: Algorithmically generates infinite problem variations in [proceduralEngine.js](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Math%20Lock/src/engine/proceduralEngine.js).

* **Full User Preference Settings**:
  * **Lock Screen Display**: ON / OFF toggle switch.
  * **Daily Notifications**: ON / OFF toggle switch.
  * **Quiet Hours (Do Not Disturb)**: Pause widget updates between 10 PM and 7 AM.
  * **Mistake Review Bank**: Automatically logs wrong answers for review.

* **High-Contrast Black & White Design System**:
  * Minimalist monochrome aesthetic (`#000000` obsidian background, crisp white typography, high-contrast active states).

---

## 🛠️ Project Structure

```
Math Lock/
├── GEMINI.md                            # Complete Project Spec & Architecture
├── README.md                            # Project Overview & Quick Start
├── ios/
│   ├── MathLockApp/
│   │   ├── MathLockApp.swift            # Native SwiftUI Main App
│   │   └── AppGroupManager.swift        # App Group Storage Manager (group.com.mathlock.app)
│   └── LockScreenWidget/
│       └── LockScreenWidget.swift       # WidgetKit Extension + AppIntent Handlers
└── src/
    ├── components/
    │   ├── OnboardingFlow.jsx           # 4-Step Setup Flow (Level -> Category -> Subject -> Cadence)
    │   ├── LockScreen.jsx               # Phone Keyguard Lockscreen Widget Simulator
    │   └── MainApp.jsx                  # Dashboard, Mistake Bank & Preference Settings
    ├── data/problems/
    │   ├── sat_math.json                # SAT / ACT Problem Bank
    │   ├── ib_math.json                 # IB Math (AA / AI) Problem Bank
    │   ├── uni_math.json                # University Calculus & Linear Algebra Bank
    │   └── competition_math.json        # AMC/AIME & Putnam Competition Bank + SVG Diagrams
    ├── engine/
    │   ├── proceduralEngine.js          # Hybrid Content Generator API
    │   └── spacedRepetition.js          # Concept Mastery Tracker
    ├── store/
    │   └── appStore.js                  # State Manager & Persistence Store
    └── styles/
        └── index.css                    # Black & White Monochrome Design System
```

---

## 🚀 Quick Start (Running Locally)

```bash
npm install
npm run dev
```

Open `http://localhost:5173` in your browser to test the interactive lockscreen simulator with SVG diagram problems, competition math tracks, onboarding setup, and settings!
