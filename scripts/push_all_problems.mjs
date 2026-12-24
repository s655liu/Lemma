/**
 * Unified PostgreSQL / Supabase Problem Bank Validator, SQL Exporter & Seeder.
 *
 * Usage:
 *   node scripts/push_all_problems.mjs --dry-run                 # Validate all 5 JSON banks only
 *   node scripts/push_all_problems.mjs --sql seeds/problems.sql  # Export portable PostgreSQL upsert SQL
 *   node scripts/push_all_problems.mjs                           # Upsert all banks to Supabase `public.problems`
 */

import { createClient } from '@supabase/supabase-js';
import dotenv from 'dotenv';
import fs from 'fs';
import path from 'path';
import { fileURLToPath } from 'url';
import {
  SUBJECTS_BY_CATEGORY as VALID_SUBJECTS_BY_CATEGORY,
  canonicalFocusTopic
} from '../src/data/curriculum.js';

dotenv.config();

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const PROBLEMS_DIR = path.resolve(__dirname, '../src/data/problems');

const BANK_FILES = [
  'sat_math.json',
  'ib_math.json',
  'ap_calculus.json',
  'uni_math.json',
  'competition_math.json'
];

const VALID_LEVELS = new Set(['foundations', 'highschool', 'university']);
const VALID_DIAGRAM_TYPES = new Set([
  'right_triangle',
  'parabola_line',
  'circle_sector',
  'parallel_transversal',
  'coordinate_triangle'
]);

function loadAndValidateProblems() {
  const rows = [];
  const seenIds = new Set();
  const errors = [];
  const statsByCategory = {};
  const statsByDifficulty = { 1: 0, 2: 0, 3: 0 };

  for (const fileName of BANK_FILES) {
    const filePath = path.join(PROBLEMS_DIR, fileName);
    if (!fs.existsSync(filePath)) {
      errors.push(`Missing problem bank file: ${filePath}`);
      continue;
    }

    const items = JSON.parse(fs.readFileSync(filePath, 'utf-8'));
    if (!Array.isArray(items)) {
      errors.push(`${fileName} must contain a JSON array`);
      continue;
    }

    for (const p of items) {
      if (!p.id || typeof p.id !== 'string') {
        errors.push(`${fileName}: problem missing string id`);
        continue;
      }
      if (seenIds.has(p.id)) {
        errors.push(`Duplicate id: ${p.id}`);
      }
      seenIds.add(p.id);

      if (!VALID_LEVELS.has(p.level)) {
        errors.push(`${p.id}: invalid level "${p.level}"`);
      }

      const validTopics = VALID_SUBJECTS_BY_CATEGORY[p.category];
      const canonical = canonicalFocusTopic(p.subject, p.category);
      if (!validTopics || !validTopics.includes(canonical)) {
        errors.push(`${p.id}: invalid category/subject "${p.category}" / "${p.subject}"`);
      }

      const difficulty = Number.isInteger(p.difficulty) ? p.difficulty : 1;
      if (difficulty < 1 || difficulty > 3) {
        errors.push(`${p.id}: difficulty must be 1..3, got ${difficulty}`);
      }

      for (const req of ['prompt', 'shortPrompt', 'correctAnswer', 'explanation']) {
        if (typeof p[req] !== 'string' || p[req].trim() === '') {
          errors.push(`${p.id}: missing required field "${req}"`);
        }
      }

      const isMultipleChoice = Array.isArray(p.options);
      if (isMultipleChoice) {
        if (p.options.length !== 4) {
          errors.push(`${p.id}: expected 4 options, got ${p.options.length}`);
        }
        if (new Set(p.options).size !== p.options.length) {
          errors.push(`${p.id}: duplicate entries in options`);
        }
        if (
          !Number.isInteger(p.correctIndex) ||
          p.correctIndex < 0 ||
          p.correctIndex >= p.options.length
        ) {
          errors.push(`${p.id}: invalid correctIndex ${p.correctIndex}`);
        } else if (p.options[p.correctIndex] !== p.correctAnswer) {
          errors.push(
            `${p.id}: options[${p.correctIndex}] ("${p.options[p.correctIndex]}") !== correctAnswer ("${p.correctAnswer}")`
          );
        }
      } else if (!Array.isArray(p.acceptableAnswers) || p.acceptableAnswers.length === 0) {
        errors.push(`${p.id}: free-response problem missing acceptableAnswers`);
      }

      if (p.diagram && !VALID_DIAGRAM_TYPES.has(p.diagram.type)) {
        errors.push(`${p.id}: unsupported diagram type "${p.diagram.type}"`);
      }

      statsByCategory[p.category] = (statsByCategory[p.category] || 0) + 1;
      statsByDifficulty[difficulty] = (statsByDifficulty[difficulty] || 0) + 1;

      rows.push({
        id: p.id,
        level: p.level,
        category: p.category,
        subject: p.subject,
        difficulty,
        prompt: p.prompt,
        short_prompt: p.shortPrompt,
        options: isMultipleChoice ? p.options : null,
        correct_index: isMultipleChoice ? p.correctIndex : null,
        correct_answer: String(p.correctAnswer),
        acceptable_answers: Array.isArray(p.acceptableAnswers) ? p.acceptableAnswers : null,
        explanation: p.explanation,
        has_diagram: Boolean(p.hasDiagram || p.diagram || p.diagramSvg),
        diagram: p.diagram || null,
        diagram_svg: p.diagramSvg || null,
        is_active: true
      });
    }
  }

  return { rows, errors, statsByCategory, statsByDifficulty };
}

function sqlLiteral(value) {
  if (value === null || value === undefined) return 'NULL';
  if (typeof value === 'boolean') return value ? 'TRUE' : 'FALSE';
  if (typeof value === 'number') return String(value);
  return `'${String(value).replace(/'/g, "''")}'`;
}

function sqlJsonb(value) {
  if (value === null || value === undefined) return 'NULL';
  return `${sqlLiteral(JSON.stringify(value))}::jsonb`;
}

function buildSeedSql(rows) {
  const lines = [
    '-- Generated by scripts/push_all_problems.mjs',
    `-- Total problems: ${rows.length}`,
    '-- Portable PostgreSQL seed (works on Supabase, Neon, RDS, Railway, or local psql)',
    'BEGIN;',
    ''
  ];

  const columns = [
    'id',
    'level',
    'category',
    'subject',
    'difficulty',
    'prompt',
    'short_prompt',
    'options',
    'correct_index',
    'correct_answer',
    'acceptable_answers',
    'explanation',
    'has_diagram',
    'diagram',
    'diagram_svg',
    'is_active'
  ];

  const valuesSql = rows.map(
    (r) =>
      `  (${[
        sqlLiteral(r.id),
        sqlLiteral(r.level),
        sqlLiteral(r.category),
        sqlLiteral(r.subject),
        sqlLiteral(r.difficulty),
        sqlLiteral(r.prompt),
        sqlLiteral(r.short_prompt),
        sqlJsonb(r.options),
        sqlLiteral(r.correct_index),
        sqlLiteral(r.correct_answer),
        sqlJsonb(r.acceptable_answers),
        sqlLiteral(r.explanation),
        sqlLiteral(r.has_diagram),
        sqlJsonb(r.diagram),
        sqlLiteral(r.diagram_svg),
        sqlLiteral(r.is_active)
      ].join(', ')})`
  );

  lines.push(`INSERT INTO public.problems (${columns.join(', ')}) VALUES`);
  lines.push(valuesSql.join(',\n'));
  lines.push('ON CONFLICT (id) DO UPDATE SET');
  lines.push(
    columns
      .filter((c) => c !== 'id')
      .map((c) => `  ${c} = EXCLUDED.${c}`)
      .join(',\n') + ';'
  );
  lines.push('');
  lines.push('COMMIT;');
  lines.push('');
  return lines.join('\n');
}

async function main() {
  const args = process.argv.slice(2);
  const dryRun = args.includes('--dry-run');
  const sqlFlagIndex = args.indexOf('--sql');
  const exportSql = sqlFlagIndex !== -1;

  const { rows, errors, statsByCategory, statsByDifficulty } = loadAndValidateProblems();

  if (errors.length > 0) {
    console.error(`Validation failed with ${errors.length} error(s):`);
    for (const err of errors) console.error(`  - ${err}`);
    process.exitCode = 1;
    return;
  }

  console.log(`Validated ${rows.length} problems across ${BANK_FILES.length} files.`);
  console.log('By category:', statsByCategory);
  console.log('By difficulty (1=Standard, 2=Hard, 3=Challenge):', statsByDifficulty);

  if (exportSql) {
    const nextArg = args[sqlFlagIndex + 1];
    const targetPath =
      nextArg && !nextArg.startsWith('--')
        ? path.resolve(process.cwd(), nextArg)
        : path.resolve(__dirname, '../supabase_seed_problems.sql');
    fs.mkdirSync(path.dirname(targetPath), { recursive: true });
    fs.writeFileSync(targetPath, buildSeedSql(rows), 'utf-8');
    console.log(`Wrote portable PostgreSQL seed SQL to ${targetPath}`);
    return;
  }

  if (dryRun) {
    console.log('Dry run complete. No database writes performed.');
    return;
  }

  const supabaseUrl = process.env.SUPABASE_URL || process.env.VITE_SUPABASE_URL;
  const serviceKey = process.env.SUPABASE_SERVICE_ROLE_KEY || process.env.DATABASE_KEY;

  if (!supabaseUrl || !serviceKey) {
    console.error(
      'Missing SUPABASE_URL (or VITE_SUPABASE_URL) and SUPABASE_SERVICE_ROLE_KEY in .env.'
    );
    console.error(
      'Tip: Run with --dry-run to validate, or --sql to generate a portable PostgreSQL seed file.'
    );
    process.exitCode = 1;
    return;
  }

  if (serviceKey.startsWith('sb_publishable_')) {
    console.error(
      'Error: Your .env is using a publishable/anon key (`sb_publishable_...`), which cannot write to `public.problems` under RLS.'
    );
    console.error(
      'Fix option A: Add `SUPABASE_SERVICE_ROLE_KEY=sb_secret_...` from Supabase Dashboard → Project Settings → API Keys into `.env`, then re-run `npm run db:push-all`.'
    );
    console.error(
      'Fix option B (no key needed): Run `npm run db:export-sql` and paste `supabase_seed_problems.sql` into Supabase SQL Editor.'
    );
    process.exitCode = 1;
    return;
  }

  console.log(`Target Supabase host: ${new URL(supabaseUrl).host}`);
  const supabase = createClient(supabaseUrl, serviceKey);
  const BATCH_SIZE = 100;
  let pushed = 0;

  for (let i = 0; i < rows.length; i += BATCH_SIZE) {
    const batch = rows.slice(i, i + BATCH_SIZE);
    const { error } = await supabase.from('problems').upsert(batch, { onConflict: 'id' });
    if (error) {
      console.error(`Upsert failed at batch starting index ${i}:`, error.message);
      if (error.message.includes('schema cache')) {
        console.error(
          "Fix: Run `NOTIFY pgrst, 'reload schema';` in Supabase SQL Editor, and verify your .env project URL matches the dashboard project."
        );
      } else {
        console.error('Make sure you have applied supabase_schema.sql in your Postgres database first.');
      }
      process.exitCode = 1;
      return;
    }
    pushed += batch.length;
    console.log(`Upserted ${pushed}/${rows.length} problems...`);
  }

  console.log(`Done! Successfully upserted all ${pushed} problems into public.problems.`);
}

main().catch((err) => {
  console.error('Unexpected error:', err);
  process.exitCode = 1;
});
