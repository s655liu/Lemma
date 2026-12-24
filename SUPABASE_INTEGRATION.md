# Supabase Architecture & Integration Plan for Lemma

## 1. Architectural Overview

Lemma currently operates with a client-side architecture using `localStorage` ([appStore.js](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Math%20Lock/src/store/appStore.js)), local JSON problem banks (e.g. [sat_math.json](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Math%20Lock/src/data/problems/sat_math.json)), procedural pattern generation ([proceduralEngine.js](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Math%20Lock/src/engine/proceduralEngine.js)), and native iOS App Group sync ([AppGroupStore.swift](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Math%20Lock/ios/Shared/AppGroupStore.swift)).

Integrating Supabase fulfills **Phase 2** of the project roadmap ([GEMINI.md](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Math%20Lock/GEMINI.md)) by introducing:

- **Dynamic Over-the-Air (OTA) Problem Sets**: Manage, expand, and update problem banks (SAT/ACT, IB Math, AP Calculus, AMC 8/10/12, AIME, Putnam) without releasing app updates.
- **Cross-Platform Cloud Sync**: Synchronize user preferences, streak counts, solved statistics, and mistake banks across Web, iOS, and Android.
- **Adaptive Spaced Repetition & Analytics**: Aggregate accuracy metrics and solve speed to dynamically personalize keyguard queues.
- **Background Widget Refresh**: Provide REST endpoints and Supabase Edge Functions for iOS `WidgetKit` background timeline updates.

---

## 2. Environment Setup

### 2.1 Dependencies
Install `@supabase/supabase-js`:
```bash
npm install @supabase/supabase-js
```

### 2.2 Environment Variables (`.env`)
Add the following keys to your `.env` file (ensure `.env` is listed in [.gitignore](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Math%20Lock/.gitignore)):
```env
VITE_SUPABASE_URL=https://<your-project-id>.supabase.co
VITE_SUPABASE_ANON_KEY=your-public-anon-key
```

### 2.3 Supabase Client Helper (`src/lib/supabase.js`)
```javascript
import { createClient } from '@supabase/supabase-js';

const supabaseUrl = import.meta.env.VITE_SUPABASE_URL;
const supabaseAnonKey = import.meta.env.VITE_SUPABASE_ANON_KEY;

export const supabase = (supabaseUrl && supabaseAnonKey)
  ? createClient(supabaseUrl, supabaseAnonKey)
  : null;
```

---

## 3. Database Schema (Supabase DDL)

Copy and run the following script in the **Supabase Dashboard → SQL Editor**:

```sql
-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- -------------------------------------------------------
-- 1. Profiles Table (User Preferences & Progress)
-- -------------------------------------------------------
CREATE TABLE public.profiles (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  level TEXT DEFAULT 'highschool',
  category TEXT DEFAULT 'SAT/ACT Prep',
  refresh_interval_hours INT DEFAULT 12,
  lockscreen_enabled BOOLEAN DEFAULT true,
  notifications_enabled BOOLEAN DEFAULT true,
  quiet_hours_enabled BOOLEAN DEFAULT true,
  streak INT DEFAULT 0,
  solved_count INT DEFAULT 0,
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- -------------------------------------------------------
-- 2. Central Problem Bank Table
-- -------------------------------------------------------
CREATE TABLE public.problems (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  level TEXT NOT NULL,           -- 'highschool', 'university', 'foundations'
  category TEXT NOT NULL,        -- 'SAT/ACT Prep', 'AMC 8/10/12', 'Putnam', etc.
  subject TEXT,                  -- 'Algebra', 'Calculus', 'Geometry'
  prompt TEXT NOT NULL,
  options JSONB,                 -- ["Option A", "Option B", "Option C", "Option D"]
  answer TEXT NOT NULL,
  explanation TEXT,
  svg_diagram TEXT,              -- SVG markup for inline geometry/matrix diagrams
  difficulty_rating INT DEFAULT 1,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- -------------------------------------------------------
-- 3. Mistake Log & Repetition History Table
-- -------------------------------------------------------
CREATE TABLE public.user_mistakes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  problem_id UUID REFERENCES public.problems(id) ON DELETE SET NULL,
  prompt TEXT NOT NULL,
  user_answer TEXT,
  correct_answer TEXT NOT NULL,
  explanation TEXT,
  category TEXT,
  level TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Indexing for high-performance filtering by category & level
CREATE INDEX idx_problems_level_category ON public.problems(level, category);
CREATE INDEX idx_user_mistakes_user_id ON public.user_mistakes(user_id);

-- -------------------------------------------------------
-- 4. Row Level Security (RLS) Policies
-- -------------------------------------------------------
ALTER TABLE public.problems ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Problems are publicly readable" 
  ON public.problems FOR SELECT USING (true);

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Users can view and update their own profile" 
  ON public.profiles FOR ALL USING (auth.uid() = id);

ALTER TABLE public.user_mistakes ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Users can manage their own mistakes" 
  ON public.user_mistakes FOR ALL USING (auth.uid() = user_id);
```

---

## 4. Hybrid Data Layer & Offline Fallback Architecture

To ensure battery budget compliance and robust offline reliability, Lemma utilizes a hybrid sync strategy:

1. **Local-First Reading**: The lock screen widget simulator reads from local memory and `localStorage`.
2. **Cloud Prefetching**: When online, the app prefetches a 48-hour queue from Supabase and caches it locally.
3. **Procedural Fallback**: If network requests fail or the device is offline, the procedural engine generates algorithmic problems on demand.

### Example Integration in `src/store/appStore.js`:

```javascript
import { supabase } from '../lib/supabase';
import { generateProblemQueue } from '../engine/proceduralEngine';

/**
 * Fetches a problem queue from Supabase with offline procedural fallback.
 */
export async function fetchProblemQueue(level, category, count = 10) {
  if (supabase) {
    try {
      const { data, error } = await supabase
        .from('problems')
        .select('*')
        .eq('level', level)
        .eq('category', category)
        .limit(count);

      if (!error && data && data.length > 0) {
        return data;
      }
    } catch (err) {
      console.warn('Supabase fetch failed, falling back to local engine:', err);
    }
  }

  // Local procedural fallback
  return generateProblemQueue(level, category, count);
}

/**
 * Synchronizes user state (streak, solved count, preferences) to Supabase.
 */
export async function syncStateToCloud(userId, state) {
  if (!supabase || !userId) return;

  try {
    await supabase.from('profiles').upsert({
      id: userId,
      level: state.preferences.level,
      category: state.preferences.category,
      refresh_interval_hours: state.preferences.refreshIntervalHours,
      lockscreen_enabled: state.preferences.lockscreenEnabled,
      notifications_enabled: state.preferences.notificationsEnabled,
      quiet_hours_enabled: state.preferences.quietHoursEnabled,
      streak: state.streak,
      solved_count: state.solvedCount,
      updated_at: new Date().toISOString()
    });
  } catch (err) {
    console.error('Cloud sync error:', err);
  }
}
```

---

## 5. Native Mobile Lockscreen Integration (iOS & Android)

### iOS `WidgetKit` Architecture
1. **Background Refresh**: The iOS main app uses `BGAppRefreshTask` to query the Supabase REST endpoint (`https://<project-id>.supabase.co/rest/v1/problems`).
2. **App Group Shared Storage**: Parsed problems are written into `AppGroupStore.swift` (`group.com.lemma.app`).
3. **TimelineProvider**: `LockScreenWidget.swift` reads the pre-computed timeline entries directly from the shared container without needing interactive web views.

### Android keyguard (`Glance` API / RemoteViews)
1. **WorkManager**: Schedules periodic background workers based on the user's refresh cadence (3h, 6h, 12h, 24h).
2. **RemoteViews Notification**: Updates keyguard notifications or Samsung Good Lock widgets with problem content and 1-tap `AppIntent` / `PendingIntent` answer reveals.

---

## 6. Seeding Pre-Authored Problems to Supabase

You can easily seed your existing JSON problem banks ([sat_math.json](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Math%20Lock/src/data/problems/sat_math.json), [ib_math.json](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Math%20Lock/src/data/problems/ib_math.json), [uni_math.json](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Math%20Lock/src/data/problems/uni_math.json), [competition_math.json](file:///c:/Users/s314l/OneDrive/Desktop/Projects/Math%20Lock/src/data/problems/competition_math.json)) using a simple Node.js seed script or directly via the Supabase Dashboard CSV import tool.
