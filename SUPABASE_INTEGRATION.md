# PostgreSQL & Supabase Storage Architecture for Lemma

## 1. Architectural Overview

Lemma uses a **3-layer offline-first PostgreSQL architecture** so the app works reliably in airplane mode and within iOS WidgetKit's tight memory/network limits while supporting over-the-air (OTA) question updates:

1. **Authoring Source of Truth (Git JSON):** `src/data/problems/*.json` holds all 411 curated questions (tagged with `difficulty: 1 | 2 | 3`) and ships inside the web and iOS bundles as the instant offline fallback.
2. **Cloud Master Database (Portable PostgreSQL):** [supabase_schema.sql](supabase_schema.sql) defines a unified PostgreSQL schema (`problems`, `user_profiles`, `user_attempts`, `user_mistakes`) that runs cleanly on **Supabase, Neon, AWS RDS, Railway, or local PostgreSQL**.
3. **On-Device Cache (Web `localStorage` / iOS App Group):** [problemRepository.js](src/lib/problemRepository.js) caches fetched category pools locally for 12 hours and falls back to the code-split bundled JSON/procedural engine if offline. On iOS, the main app syncs a compact 48-hour queue into `group.com.lemma.app` so `LemmaWidget` never makes blocking network requests.

---

## 2. Database Tables (`supabase_schema.sql`)

| Table | Purpose |
|---|---|
| `public.problems` | Unified question bank across all 8 curated tracks (`id TEXT PRIMARY KEY`, `difficulty 1..3`, `options JSONB`, `acceptable_answers JSONB`, `diagram JSONB`, `is_active`, `updated_at`). |
| `public.user_profiles` | User preferences (level, category, subjects, difficulty range, refresh cadence 3/6/12/24h, quiet hours, streak, solved count). |
| `public.user_attempts` | Per-attempt accuracy, solve duration, and surface (`lockscreen`, `notification`, `home_widget`, `app`) for spaced repetition. |
| `public.user_mistakes` | Synced mistake bank with `resolved` state. |

When executed on **Supabase**, the conditional `DO $$` block automatically links `user_profiles.id` to `auth.users(id)` and enables Row Level Security (public `SELECT` on active `problems`, per-user `auth.uid()` isolation on user tables, zero public writes). On standalone PostgreSQL (Neon/RDS/local), the core tables, indexes, constraints, and triggers install cleanly with no Supabase dependency.

---

## 3. Setup & Seeding Workflow

### Option A: Supabase (Managed PostgreSQL)
1. Open **Supabase Dashboard → SQL Editor** and run [supabase_schema.sql](supabase_schema.sql).
2. Configure `.env` (never commit `.env`):
   ```env
   VITE_SUPABASE_URL=https://<your-project-id>.supabase.co
   VITE_SUPABASE_ANON_KEY=your-public-anon-key
   SUPABASE_SERVICE_ROLE_KEY=your-service-role-key
   ```
3. Validate and push all 411 problems across all 5 JSON banks:
   ```bash
   npm run db:validate
   npm run db:push-all
   ```

### Option B: Standalone PostgreSQL (Neon, RDS, Railway, Local `psql`)
1. Generate the portable `INSERT ... ON CONFLICT DO UPDATE` seed file:
   ```bash
   npm run db:export-sql
   ```
2. Apply schema and seed via `psql`:
   ```bash
   psql "$DATABASE_URL" -f supabase_schema.sql
   psql "$DATABASE_URL" -f supabase_seed_problems.sql
   ```

---

## 4. Client Usage (Offline-First Fetch)

Use [problemRepository.js](src/lib/problemRepository.js) in web/app code:

```javascript
import { fetchProblemQueueWithFallback } from './lib/problemRepository';

const queue = await fetchProblemQueueWithFallback({
  level: 'highschool',
  category: 'AP Calculus',
  subjects: ['Basic Derivatives', 'Limits & Continuity'],
  minDifficulty: 2,
  maxDifficulty: 3,
  count: 10
});
```

If `.env` is unset or the user is offline, it seamlessly falls back to [proceduralEngine.js](src/engine/proceduralEngine.js).
