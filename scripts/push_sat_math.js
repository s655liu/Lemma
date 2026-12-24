import { createClient } from '@supabase/supabase-js';
import dotenv from 'dotenv';
import fs from 'fs';
import path from 'path';
import { fileURLToPath } from 'url';

dotenv.config();

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

const supabaseUrl = process.env.SUPABASE_URL || process.env.VITE_SUPABASE_URL;
const supabaseKey =
  process.env.SUPABASE_SERVICE_ROLE_KEY ||
  process.env.DATABASE_KEY;

if (!supabaseUrl || !supabaseKey) {
  console.error('Error: Missing SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY in environment variables.');
  process.exitCode = 1;
} else {
  console.log(`📡 Connecting to Supabase at: ${supabaseUrl}`);
  const supabase = createClient(supabaseUrl, supabaseKey);

  async function pushSatMathProblems() {
    const jsonPath = path.resolve(__dirname, '../src/data/problems/sat_math.json');

    if (!fs.existsSync(jsonPath)) {
      console.error(`❌ Error: sat_math.json file not found at ${jsonPath}`);
      process.exitCode = 1;
      return;
    }

    const rawData = fs.readFileSync(jsonPath, 'utf-8');
    const satProblems = JSON.parse(rawData);

    console.log(`📦 Loaded ${satProblems.length} SAT Math problems from sat_math.json.`);

    const numericRows = satProblems.map((p) => ({
      id: parseInt(p.id.replace(/\D/g, ''), 10) || p.id,
      level: p.level || 'highschool',
      category: p.category || 'SAT/ACT Prep',
      subject: p.subject || null,
      prompt: p.prompt,
      short_prompt: p.shortPrompt || null,
      options: p.options || [],
      correct_index: typeof p.correctIndex === 'number' ? p.correctIndex : null,
      correct_answer: String(p.correctAnswer),
      explanation: p.explanation || null,
      has_diagram: Boolean(p.hasDiagram),
      diagram_svg: p.diagramSvg || p.svgDiagram || p.svg_diagram || null,
    }));

    console.log(`🚀 Pushing ${numericRows.length} problems into Supabase 'sat_problems' table...`);

    let { error } = await supabase
      .from('sat_problems')
      .upsert(numericRows, { onConflict: 'id' });

    // Retry with string IDs if syntax error occurs
    if (error && error.message.includes('syntax for type')) {
      console.log('🔄 Retrying with string ID format...');
      const stringRows = satProblems.map((p, i) => ({
        ...numericRows[i],
        id: p.id,
      }));

      const retry = await supabase
        .from('sat_problems')
        .upsert(stringRows, { onConflict: 'id' });
      error = retry.error;
    }

    if (error) {
      console.error('\n❌ Could not push to Supabase table sat_problems:', error.message);
      console.error('\n💡 Reason: The table "sat_problems" in Supabase is missing required columns (like category, prompt, options, etc.).\n');
      console.error('📋 Copy & run this SQL in Supabase Dashboard -> SQL Editor:\n');
      console.error(`--------------------------------------------------------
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

ALTER TABLE public.sat_problems ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Allow public read on sat_problems" ON public.sat_problems;
CREATE POLICY "Allow public read on sat_problems" ON public.sat_problems FOR SELECT USING (true);
-- Run this script with SUPABASE_SERVICE_ROLE_KEY to seed rows securely without enabling public writes.
--------------------------------------------------------\n`);
      process.exitCode = 1;
      return;
    }

    console.log(`\n🎉 SUCCESS! Pushed all ${numericRows.length} SAT Math problems to 'sat_problems' table!`);
  }

  pushSatMathProblems().catch((err) => {
    console.error('❌ Unexpected error during push script:', err);
    process.exitCode = 1;
  });
}
