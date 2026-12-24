// Offline-first PostgreSQL (Supabase) Problem Repository with Local Cache & Lazy JSON Fallback

import { buildQueueFromPool, generateProblemQueueAsync } from '../engine/proceduralEngine.js';

const CACHE_PREFIX = 'lemma_pg_problems_cache_v1_';
const CACHE_TTL_MS = 12 * 60 * 60 * 1000; // 12 hours

/**
 * Maps a snake_case PostgreSQL `public.problems` row into Lemma's camelCase MathProblem model.
 */
export function mapRowToProblem(row) {
  return {
    id: row.id,
    level: row.level,
    category: row.category,
    subject: row.subject,
    difficulty: row.difficulty ?? 1,
    prompt: row.prompt,
    shortPrompt: row.short_prompt || row.prompt,
    options: Array.isArray(row.options) ? row.options : undefined,
    correctIndex: typeof row.correct_index === 'number' ? row.correct_index : undefined,
    correctAnswer: row.correct_answer,
    acceptableAnswers: Array.isArray(row.acceptable_answers) ? row.acceptable_answers : undefined,
    explanation: row.explanation,
    hasDiagram: Boolean(row.has_diagram || row.diagram || row.diagram_svg),
    diagram: row.diagram || undefined,
    diagramSvg: row.diagram_svg || undefined
  };
}

function readCachedCategory(category) {
  if (typeof localStorage === 'undefined') return null;
  try {
    const raw = localStorage.getItem(`${CACHE_PREFIX}${category}`);
    if (!raw) return null;
    const parsed = JSON.parse(raw);
    if (!parsed || !Array.isArray(parsed.items)) return null;
    return parsed;
  } catch {
    return null;
  }
}

function writeCachedCategory(category, items) {
  if (typeof localStorage === 'undefined') return;
  try {
    localStorage.setItem(
      `${CACHE_PREFIX}${category}`,
      JSON.stringify({ fetchedAt: Date.now(), items })
    );
  } catch {
    // Ignore storage quota errors in restricted/private browsers
  }
}

function isSupabaseConfigured() {
  const env = typeof import.meta !== 'undefined' ? import.meta.env : undefined;
  return Boolean(env?.VITE_SUPABASE_URL && env?.VITE_SUPABASE_ANON_KEY);
}

/**
 * Fetches problems for a category from PostgreSQL (via Supabase) with a 12-hour localStorage cache,
 * falling back cleanly to the code-split bundled JSON/procedural engine when offline or unconfigured.
 */
export async function fetchProblemQueueWithFallback({
  level = 'highschool',
  category = 'SAT/ACT Prep',
  subjects = [],
  count = 10,
  minDifficulty = 1,
  maxDifficulty = 3
} = {}) {
  if (level === 'foundations' || !isSupabaseConfigured()) {
    return generateProblemQueueAsync(level, category, count, subjects, {
      minDifficulty,
      maxDifficulty
    });
  }

  let pool = null;
  const cached = readCachedCategory(category);
  const cacheFresh = cached && Date.now() - cached.fetchedAt < CACHE_TTL_MS;

  if (cacheFresh) {
    pool = cached.items;
  } else {
    try {
      const { supabase } = await import('./supabase');
      if (supabase) {
        const { data, error } = await supabase
          .from('problems')
          .select(
            'id, level, category, subject, difficulty, prompt, short_prompt, options, correct_index, correct_answer, acceptable_answers, explanation, has_diagram, diagram, diagram_svg'
          )
          .eq('category', category)
          .eq('is_active', true);

        if (!error && Array.isArray(data) && data.length > 0) {
          pool = data.map(mapRowToProblem);
          writeCachedCategory(category, pool);
        } else if (cached) {
          pool = cached.items;
        }
      }
    } catch {
      if (cached) pool = cached.items;
    }
  }

  if (!pool || pool.length === 0) {
    return generateProblemQueueAsync(level, category, count, subjects, {
      minDifficulty,
      maxDifficulty
    });
  }

  return buildQueueFromPool(pool, {
    category,
    subjects,
    count,
    minDifficulty,
    maxDifficulty
  });
}
