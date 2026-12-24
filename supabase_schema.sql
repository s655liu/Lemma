-- ---------------------------------------------------------------------------
-- Lemma — Portable PostgreSQL Schema (Supabase, Neon, RDS, or Local Postgres)
-- ---------------------------------------------------------------------------
-- Tables:
--   1. public.problems       — Unified math question bank (all tracks & levels)
--   2. public.user_profiles  — Preferences, cadence, streak, solved totals
--   3. public.user_attempts  — Attempt log for spaced repetition & difficulty calibration
--   4. public.user_mistakes  — Active mistake bank for review queues
--
-- Notes:
--   - Runs cleanly on BOTH Supabase (auto-attaches auth.users FKs + RLS)
--     and standalone PostgreSQL (Neon, RDS, Railway, Docker).
--   - Seeding/writes to `problems` require a server-side service role or DB owner;
--     public clients only have SELECT access to active problems.
-- ---------------------------------------------------------------------------

CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- Shared updated_at trigger function
CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$;

-- ---------------------------------------------------------------------------
-- 1. Unified Problem Bank
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.problems (
  id TEXT PRIMARY KEY,                              -- e.g. 'sat_071', 'ib_069', 'comp_uni_034'
  level TEXT NOT NULL CHECK (level IN ('foundations', 'highschool', 'university')),
  category TEXT NOT NULL,                           -- 'SAT/ACT Prep', 'IB Math (AA/AI)', 'AP Calculus', etc.
  subject TEXT NOT NULL,                            -- Onboarding focus topic or subtopic
  difficulty SMALLINT NOT NULL DEFAULT 1 CHECK (difficulty BETWEEN 1 AND 3),
  prompt TEXT NOT NULL,
  short_prompt TEXT NOT NULL,
  options JSONB,                                    -- 4-element JSON array for MC; NULL for free-response
  correct_index SMALLINT,                           -- 0..3 for MC; NULL for free-response
  correct_answer TEXT NOT NULL,
  acceptable_answers JSONB,                         -- Equivalent answer strings for free-response grading
  explanation TEXT NOT NULL,
  has_diagram BOOLEAN NOT NULL DEFAULT false,
  diagram JSONB,                                    -- Parametric DiagramSpec JSON
  diagram_svg TEXT,                                 -- Optional sanitized SVG fallback
  is_active BOOLEAN NOT NULL DEFAULT true,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT problems_mc_consistency CHECK (
    (options IS NULL AND correct_index IS NULL)
    OR (
      jsonb_typeof(options) = 'array'
      AND jsonb_array_length(options) >= 2
      AND correct_index IS NOT NULL
      AND correct_index >= 0
      AND correct_index < jsonb_array_length(options)
    )
  )
);

CREATE INDEX IF NOT EXISTS idx_problems_track_active
  ON public.problems (level, category, subject, difficulty)
  WHERE is_active = true;

CREATE INDEX IF NOT EXISTS idx_problems_category_diagram
  ON public.problems (category, has_diagram)
  WHERE is_active = true;

CREATE INDEX IF NOT EXISTS idx_problems_updated_at
  ON public.problems (updated_at DESC);

DROP TRIGGER IF EXISTS trg_problems_updated_at ON public.problems;
CREATE TRIGGER trg_problems_updated_at
  BEFORE UPDATE ON public.problems
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

-- ---------------------------------------------------------------------------
-- 2. User Profiles & Widget Preferences
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.user_profiles (
  id UUID PRIMARY KEY,
  level TEXT NOT NULL DEFAULT 'highschool' CHECK (level IN ('foundations', 'highschool', 'university')),
  category TEXT NOT NULL DEFAULT 'SAT/ACT Prep',
  subjects JSONB NOT NULL DEFAULT '["Heart of Algebra"]'::jsonb,
  min_difficulty SMALLINT NOT NULL DEFAULT 1 CHECK (min_difficulty BETWEEN 1 AND 3),
  max_difficulty SMALLINT NOT NULL DEFAULT 3 CHECK (max_difficulty BETWEEN 1 AND 3),
  refresh_interval_hours SMALLINT NOT NULL DEFAULT 12 CHECK (refresh_interval_hours IN (3, 6, 12, 24)),
  lockscreen_enabled BOOLEAN NOT NULL DEFAULT true,
  notifications_enabled BOOLEAN NOT NULL DEFAULT false,
  quiet_hours_enabled BOOLEAN NOT NULL DEFAULT true,
  streak INT NOT NULL DEFAULT 0 CHECK (streak >= 0),
  solved_count INT NOT NULL DEFAULT 0 CHECK (solved_count >= 0),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT user_profiles_difficulty_range CHECK (min_difficulty <= max_difficulty)
);

DROP TRIGGER IF EXISTS trg_user_profiles_updated_at ON public.user_profiles;
CREATE TRIGGER trg_user_profiles_updated_at
  BEFORE UPDATE ON public.user_profiles
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

-- ---------------------------------------------------------------------------
-- 3. User Attempts (Spaced Repetition & Accuracy Telemetry)
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.user_attempts (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.user_profiles(id) ON DELETE CASCADE,
  problem_id TEXT REFERENCES public.problems(id) ON DELETE SET NULL,
  is_correct BOOLEAN NOT NULL,
  submitted_answer TEXT,
  solve_time_ms INT CHECK (solve_time_ms IS NULL OR solve_time_ms >= 0),
  surface TEXT NOT NULL DEFAULT 'app' CHECK (surface IN ('lockscreen', 'notification', 'home_widget', 'app')),
  attempted_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_user_attempts_user_time
  ON public.user_attempts (user_id, attempted_at DESC);

CREATE INDEX IF NOT EXISTS idx_user_attempts_user_problem
  ON public.user_attempts (user_id, problem_id);

-- ---------------------------------------------------------------------------
-- 4. User Mistake Bank (Review Queue)
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.user_mistakes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.user_profiles(id) ON DELETE CASCADE,
  problem_id TEXT REFERENCES public.problems(id) ON DELETE SET NULL,
  prompt TEXT NOT NULL,
  user_answer TEXT,
  correct_answer TEXT NOT NULL,
  explanation TEXT,
  category TEXT NOT NULL,
  level TEXT NOT NULL,
  resolved BOOLEAN NOT NULL DEFAULT false,
  logged_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_user_mistakes_user_active
  ON public.user_mistakes (user_id, resolved, logged_at DESC);

-- ---------------------------------------------------------------------------
-- 5. Conditional Supabase Auth Foreign Key & Row Level Security (RLS)
--    Skipped safely on vanilla PostgreSQL where `auth.users` does not exist.
-- ---------------------------------------------------------------------------
DO $$
BEGIN
  IF EXISTS (
    SELECT 1
    FROM information_schema.tables
    WHERE table_schema = 'auth' AND table_name = 'users'
  ) THEN
    IF NOT EXISTS (
      SELECT 1 FROM pg_constraint WHERE conname = 'user_profiles_auth_user_fk'
    ) THEN
      ALTER TABLE public.user_profiles
        ADD CONSTRAINT user_profiles_auth_user_fk
        FOREIGN KEY (id) REFERENCES auth.users(id) ON DELETE CASCADE;
    END IF;

    -- Enable RLS on all user-facing tables
    ALTER TABLE public.problems ENABLE ROW LEVEL SECURITY;
    ALTER TABLE public.user_profiles ENABLE ROW LEVEL SECURITY;
    ALTER TABLE public.user_attempts ENABLE ROW LEVEL SECURITY;
    ALTER TABLE public.user_mistakes ENABLE ROW LEVEL SECURITY;

    -- Problems: read-only public access to active rows (writes via service role only)
    DROP POLICY IF EXISTS "Public read active problems" ON public.problems;
    CREATE POLICY "Public read active problems"
      ON public.problems FOR SELECT
      USING (is_active = true);

    -- Profiles: users can only read/write their own row
    DROP POLICY IF EXISTS "Users manage own profile" ON public.user_profiles;
    CREATE POLICY "Users manage own profile"
      ON public.user_profiles FOR ALL
      USING (auth.uid() = id)
      WITH CHECK (auth.uid() = id);

    -- Attempts: users can only read/insert their own attempts
    DROP POLICY IF EXISTS "Users manage own attempts" ON public.user_attempts;
    CREATE POLICY "Users manage own attempts"
      ON public.user_attempts FOR ALL
      USING (auth.uid() = user_id)
      WITH CHECK (auth.uid() = user_id);

    -- Mistakes: users can only manage their own mistakes
    DROP POLICY IF EXISTS "Users manage own mistakes" ON public.user_mistakes;
    CREATE POLICY "Users manage own mistakes"
      ON public.user_mistakes FOR ALL
      USING (auth.uid() = user_id)
      WITH CHECK (auth.uid() = user_id);

    -- Explicit PostgREST role grants
    GRANT USAGE ON SCHEMA public TO anon, authenticated, service_role;
    GRANT SELECT ON public.problems TO anon, authenticated;
    GRANT ALL ON public.problems TO service_role;
    GRANT ALL ON public.user_profiles, public.user_attempts, public.user_mistakes TO authenticated, service_role;

    -- Reload Supabase PostgREST schema cache so newly created tables are immediately visible via API
    PERFORM pg_notify('pgrst', 'reload schema');
  END IF;
END
$$;
