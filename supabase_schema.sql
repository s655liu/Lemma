-- -------------------------------------------------------
-- Math Lock Supabase Schema for `sat_problems`
-- Run this in Supabase Dashboard -> SQL Editor
-- -------------------------------------------------------

-- 1. Create sat_problems table if it doesn't exist
CREATE TABLE IF NOT EXISTS public.sat_problems (
  id INT PRIMARY KEY,
  level TEXT DEFAULT 'highschool',
  category TEXT DEFAULT 'SAT/ACT Prep',
  subject TEXT,
  prompt TEXT NOT NULL,
  short_prompt TEXT,
  options JSONB NOT NULL,
  correct_index INT,
  correct_answer TEXT NOT NULL,
  explanation TEXT,
  has_diagram BOOLEAN DEFAULT false,
  diagram_svg TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 2. If sat_problems already exists, add any missing columns safely
ALTER TABLE public.sat_problems ADD COLUMN IF NOT EXISTS level TEXT DEFAULT 'highschool';
ALTER TABLE public.sat_problems ADD COLUMN IF NOT EXISTS category TEXT DEFAULT 'SAT/ACT Prep';
ALTER TABLE public.sat_problems ADD COLUMN IF NOT EXISTS subject TEXT;
ALTER TABLE public.sat_problems ADD COLUMN IF NOT EXISTS prompt TEXT;
ALTER TABLE public.sat_problems ADD COLUMN IF NOT EXISTS short_prompt TEXT;
ALTER TABLE public.sat_problems ADD COLUMN IF NOT EXISTS options JSONB;
ALTER TABLE public.sat_problems ADD COLUMN IF NOT EXISTS correct_index INT;
ALTER TABLE public.sat_problems ADD COLUMN IF NOT EXISTS correct_answer TEXT;
ALTER TABLE public.sat_problems ADD COLUMN IF NOT EXISTS explanation TEXT;
ALTER TABLE public.sat_problems ADD COLUMN IF NOT EXISTS has_diagram BOOLEAN DEFAULT false;
ALTER TABLE public.sat_problems ADD COLUMN IF NOT EXISTS diagram_svg TEXT;

-- 3. Enable Row Level Security & set read-only public policy
-- NOTE: Writes/seeding must use SUPABASE_SERVICE_ROLE_KEY (server/CLI only), never a public write policy.
ALTER TABLE public.sat_problems ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Allow public read on sat_problems" ON public.sat_problems;
CREATE POLICY "Allow public read on sat_problems"
  ON public.sat_problems FOR SELECT USING (true);

DROP POLICY IF EXISTS "Allow public write on sat_problems" ON public.sat_problems;
