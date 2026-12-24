// Procedural Math Engine + Lazy-Loaded JSON Problem Bank Loader for Lemma

import { canonicalFocusTopic, matchesSubjects } from '../data/curriculum.js';

export { canonicalFocusTopic, matchesSubjects };

const randInt = (min, max) => Math.floor(Math.random() * (max - min + 1)) + min;
const pickRandom = (arr) => arr[Math.floor(Math.random() * arr.length)];
const gcd = (a, b) => (b === 0 ? a : gcd(b, a % b));

function shuffleOptions(correctAnswer, distractors) {
  const uniqueDistractors = Array.from(new Set(distractors.filter((d) => d !== correctAnswer)));
  while (uniqueDistractors.length < 3) {
    const fallback =
      typeof correctAnswer === 'number'
        ? correctAnswer + randInt(1, 10)
        : `${correctAnswer} (Alt ${uniqueDistractors.length + 1})`;
    if (fallback !== correctAnswer && !uniqueDistractors.includes(fallback)) {
      uniqueDistractors.push(fallback);
    }
  }

  const options = [correctAnswer, ...uniqueDistractors.slice(0, 3)];
  for (let i = options.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1));
    [options[i], options[j]] = [options[j], options[i]];
  }

  const correctIndex = options.indexOf(correctAnswer);
  return { options, correctIndex };
}

// Lazy dynamic-import loaders so Vite code-splits each problem bank into its own chunk
const BANK_FILE_LOADERS = {
  sat: () => import('../data/problems/sat_math.json').then((m) => m.default),
  ib: () => import('../data/problems/ib_math.json').then((m) => m.default),
  ap_calc: () => import('../data/problems/ap_calculus.json').then((m) => m.default),
  uni: () => import('../data/problems/uni_math.json').then((m) => m.default),
  comp: () => import('../data/problems/competition_math.json').then((m) => m.default)
};

const loadedFileCache = new Map();

function resolveBankKey(category) {
  switch (category) {
    case 'SAT/ACT Prep':
      return { key: 'sat', filter: null };
    case 'IB Math':
    case 'IB Math (AA/AI)':
      return { key: 'ib', filter: null };
    case 'AP Calculus':
      return { key: 'ap_calc', filter: null };
    case 'University Calculus':
    case 'Linear Algebra':
    case 'Discrete Math':
      return { key: 'uni', filter: (p) => p.category === category };
    case 'High School Competition (AMC/AIME)':
      return { key: 'comp', filter: (p) => p.category.includes('High School Competition') };
    case 'University Competition (Putnam/IMC)':
      return { key: 'comp', filter: (p) => p.category.includes('University Competition') };
    default:
      return null;
  }
}

export async function loadStaticBank(category) {
  const spec = resolveBankKey(category);
  if (!spec) return null;

  let bank = loadedFileCache.get(spec.key);
  if (!bank) {
    bank = await BANK_FILE_LOADERS[spec.key]();
    loadedFileCache.set(spec.key, bank);
  }
  return spec.filter ? bank.filter(spec.filter) : bank;
}

function getCachedStaticBankSync(category) {
  const spec = resolveBankKey(category);
  if (!spec) return null;
  const bank = loadedFileCache.get(spec.key);
  if (!bank) return null;
  return spec.filter ? bank.filter(spec.filter) : bank;
}

const FOUNDATIONS_SUBJECT_KIND = {
  'Speed Addition': 'addition',
  'Multiplication Drills': 'multiplication',
  'Arithmetic Shortcuts': 'shortcut',
  'Quick % Calculations': 'percentage',
  'Ratio & Proportions': 'ratio',
  'Fraction Simplification': 'fraction',
  'Equivalent Fractions': 'equiv_fraction'
};

function resolveFoundationsKinds(category, subjects = []) {
  const matched = (subjects || []).map((s) => FOUNDATIONS_SUBJECT_KIND[s]).filter(Boolean);
  if (matched.length > 0) return matched;
  if (category === 'Percentages') return ['percentage', 'ratio'];
  if (category === 'Fractions') return ['fraction', 'equiv_fraction'];
  return ['addition', 'multiplication', 'shortcut'];
}

// PROCEDURAL PROCEDURES FOR INFINITE DRILLS
function generateMentalMath(category = 'Mental Math', subjects = [], salt = 0) {
  const types = resolveFoundationsKinds(category, subjects);
  const type = types[salt % types.length];

  if (type === 'addition') {
    const a = randInt(15, 89);
    const b = randInt(14, 95);
    const ans = a + b;
    const distractors = [ans + 10, ans - 10, ans + 2, ans - 2];
    const { options, correctIndex } = shuffleOptions(ans.toString(), distractors.map(String));

    return {
      id: `mental_add_${Date.now()}_${randInt(100, 999)}`,
      level: 'foundations',
      category: 'Mental Math',
      subject: 'Speed Addition',
      difficulty: 1,
      prompt: `Solve: ${a} + ${b}`,
      shortPrompt: `${a} + ${b} = ?`,
      options,
      correctIndex,
      correctAnswer: ans.toString(),
      explanation: `${a} + ${b} = ${ans}.`
    };
  }

  if (type === 'multiplication') {
    const a = randInt(6, 15);
    const b = randInt(7, 19);
    const ans = a * b;
    const distractors = [ans + a, ans - b, ans + 10, ans - 10];
    const { options, correctIndex } = shuffleOptions(ans.toString(), distractors.map(String));

    return {
      id: `mental_mult_${Date.now()}_${randInt(100, 999)}`,
      level: 'foundations',
      category: 'Mental Math',
      subject: 'Multiplication Drills',
      difficulty: 1,
      prompt: `Evaluate: ${a} × ${b}`,
      shortPrompt: `${a} × ${b} = ?`,
      options,
      correctIndex,
      correctAnswer: ans.toString(),
      explanation: `${a} × ${b} = ${ans}.`
    };
  }

  if (type === 'shortcut') {
    const variant = randInt(0, 2);
    if (variant === 0) {
      const k = randInt(4, 19);
      const n = k * 4;
      const ans = k * 100;
      const { options, correctIndex } = shuffleOptions(
        ans.toString(),
        [ans + 25, ans - 25, ans + 100, Math.max(25, ans - 100)].map(String)
      );
      return {
        id: `mental_short_${Date.now()}_${randInt(100, 999)}`,
        level: 'foundations',
        category: 'Mental Math',
        subject: 'Arithmetic Shortcuts',
        difficulty: 2,
        prompt: `Use the ×25 shortcut: ${n} × 25`,
        shortPrompt: `${n} × 25 = ?`,
        options,
        correctIndex,
        correctAnswer: ans.toString(),
        explanation: `Divide by 4 and multiply by 100: (${n}/4) × 100 = ${k} × 100 = ${ans}.`
      };
    }
    if (variant === 1) {
      const t = randInt(2, 9);
      const n = t * 10 + 5;
      const ans = n * n;
      const { options, correctIndex } = shuffleOptions(
        ans.toString(),
        [ans + 100, ans - 100, t * t * 100 + 25, ans + 50].map(String)
      );
      return {
        id: `mental_short_${Date.now()}_${randInt(100, 999)}`,
        level: 'foundations',
        category: 'Mental Math',
        subject: 'Arithmetic Shortcuts',
        difficulty: 2,
        prompt: `Compute mentally: ${n}²`,
        shortPrompt: `${n}² = ?`,
        options,
        correctIndex,
        correctAnswer: ans.toString(),
        explanation: `For numbers ending in 5, compute ${t} × ${t + 1} = ${t * (t + 1)} and append 25 ⟹ ${ans}.`
      };
    }
    const n = randInt(12, 48);
    const ans = n * 99;
    const { options, correctIndex } = shuffleOptions(
      ans.toString(),
      [ans + 10, ans - 10, n * 100 + n, ans + 1].map(String)
    );
    return {
      id: `mental_short_${Date.now()}_${randInt(100, 999)}`,
      level: 'foundations',
      category: 'Mental Math',
      subject: 'Arithmetic Shortcuts',
      difficulty: 2,
      prompt: `Use the ×99 shortcut: ${n} × 99`,
      shortPrompt: `${n} × 99 = ?`,
      options,
      correctIndex,
      correctAnswer: ans.toString(),
      explanation: `${n} × (100 - 1) = ${n * 100} - ${n} = ${ans}.`
    };
  }

  if (type === 'percentage') {
    const pct = pickRandom([10, 15, 20, 25, 50]);
    const val = randInt(4, 24) * (pct === 15 ? 20 : 10);
    const ans = (pct / 100) * val;
    const distractors = [ans + val * 0.05, ans * 2, Math.max(1, ans - 5)];
    const { options, correctIndex } = shuffleOptions(ans.toString(), distractors.map(String));

    return {
      id: `mental_pct_${Date.now()}_${randInt(100, 999)}`,
      level: 'foundations',
      category: 'Percentages',
      subject: 'Quick % Calculations',
      difficulty: 1,
      prompt: `What is ${pct}% of ${val}?`,
      shortPrompt: `${pct}% of ${val} = ?`,
      options,
      correctIndex,
      correctAnswer: ans.toString(),
      explanation: `${pct}% of ${val} = (${pct}/100) × ${val} = ${ans}.`
    };
  }

  if (type === 'ratio') {
    const a = randInt(2, 7);
    const b = randInt(3, 9);
    const k = randInt(2, 6);
    const c = a * k;
    const ans = b * k;
    const { options, correctIndex } = shuffleOptions(
      ans.toString(),
      [ans + b, Math.max(1, ans - b), ans + k, a * b].map(String)
    );
    return {
      id: `mental_ratio_${Date.now()}_${randInt(100, 999)}`,
      level: 'foundations',
      category: 'Percentages',
      subject: 'Ratio & Proportions',
      difficulty: 1,
      prompt: `Solve the proportion: ${a} : ${b} = ${c} : x. What is x?`,
      shortPrompt: `${a} : ${b} = ${c} : x, x = ?`,
      options,
      correctIndex,
      correctAnswer: ans.toString(),
      explanation: `Scale factor is ${c}/${a} = ${k}, so x = ${b} × ${k} = ${ans}.`
    };
  }

  if (type === 'equiv_fraction') {
    let n = randInt(2, 6);
    let d = randInt(n + 1, 9);
    const divisor = gcd(n, d);
    n = n / divisor;
    d = d / divisor;
    const mult = randInt(2, 6);
    const targetDen = d * mult;
    const ans = n * mult;
    const { options, correctIndex } = shuffleOptions(
      ans.toString(),
      [ans + 1, Math.max(1, ans - 1), ans + mult, n + mult].map(String)
    );
    return {
      id: `mental_eqfrac_${Date.now()}_${randInt(100, 999)}`,
      level: 'foundations',
      category: 'Fractions',
      subject: 'Equivalent Fractions',
      difficulty: 1,
      prompt: `Find x so that the fractions are equivalent: ${n}/${d} = x/${targetDen}`,
      shortPrompt: `${n}/${d} = x/${targetDen}, x = ?`,
      options,
      correctIndex,
      correctAnswer: ans.toString(),
      explanation: `Multiply numerator and denominator by ${mult}: ${n} × ${mult} = ${ans}.`
    };
  }

  let n = randInt(2, 6);
  let d = randInt(n + 1, 9);
  const divisor = gcd(n, d);
  n = n / divisor;
  d = d / divisor;
  const multiplier = randInt(2, 4);
  const numStr = `${n * multiplier}/${d * multiplier}`;
  const ans = `${n}/${d}`;
  const distractors = [`${n + 1}/${d}`, `${n}/${d + 1}`, `${n * 2}/${d + 1}`];
  const { options, correctIndex } = shuffleOptions(ans, distractors);

  return {
    id: `mental_frac_${Date.now()}_${randInt(100, 999)}`,
    level: 'foundations',
    category: 'Fractions',
    subject: 'Fraction Simplification',
    difficulty: 1,
    prompt: `Simplify the fraction: ${numStr}`,
    shortPrompt: `Simplify ${numStr}`,
    options,
    correctIndex,
    correctAnswer: ans,
    explanation: `Divide numerator and denominator by ${multiplier} to get ${ans}.`
  };
}

function generateProceduralHighSchool(category) {
  const a = randInt(2, 7);
  const b = randInt(3, 15);
  const x = randInt(2, 9);
  const c = a * x + b;
  const ans = x;
  const distractors = [x + 1, x - 1, x + 2, a + b];
  const { options, correctIndex } = shuffleOptions(ans.toString(), distractors.map(String));

  return {
    id: `hs_proc_${Date.now()}_${randInt(100, 999)}`,
    level: 'highschool',
    category: category || 'SAT/ACT Prep',
    subject: 'Equations',
    difficulty: 1,
    prompt: `If ${a}x + ${b} = ${c}, what is the value of x?`,
    shortPrompt: `${a}x + ${b} = ${c}, x = ?`,
    options,
    correctIndex,
    correctAnswer: ans.toString(),
    explanation: `${a}x = ${c} - ${b} = ${c - b} ⟹ x = ${x}.`
  };
}

/**
 * Filters a problem pool by difficulty and focus topics, shuffles it, guarantees
 * at least one diagram question when available, and returns `count` queued slots.
 */
export function buildQueueFromPool(
  pool,
  { category = '', subjects = [], count = 10, minDifficulty = 1, maxDifficulty = 3 } = {}
) {
  if (!Array.isArray(pool) || pool.length === 0) return [];

  const difficultyFiltered = pool.filter((p) => {
    const diff = p.difficulty ?? 1;
    return diff >= minDifficulty && diff <= maxDifficulty;
  });
  const basePool = difficultyFiltered.length > 0 ? difficultyFiltered : pool;

  const subjectFiltered =
    subjects && subjects.length > 0
      ? basePool.filter((p) => matchesSubjects(p, subjects, category))
      : basePool;
  const finalPool = subjectFiltered.length > 0 ? subjectFiltered : basePool;

  const shuffled = [...finalPool];
  for (let i = shuffled.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1));
    [shuffled[i], shuffled[j]] = [shuffled[j], shuffled[i]];
  }

  // Guarantee at least one diagram question appears in the queue when the filtered track has any
  const hasVisual = (p) => Boolean(p?.diagram || p?.diagramSvg || p?.hasDiagram);
  const firstSlice = shuffled.slice(0, count);
  if (!firstSlice.some(hasVisual)) {
    const diagramIdx = shuffled.findIndex(hasVisual);
    if (diagramIdx !== -1 && count > 1) {
      const insertAt = Math.min(2, shuffled.length - 1);
      [shuffled[insertAt], shuffled[diagramIdx]] = [shuffled[diagramIdx], shuffled[insertAt]];
    }
  }

  const now = Date.now();
  const queue = [];
  for (let i = 0; i < count; i++) {
    const item = shuffled[i % shuffled.length];
    queue.push({ ...item, id: `${item.id}_${now}_${i}` });
  }
  return queue;
}

// SYNCHRONOUS GENERATOR (uses already-loaded static cache or procedural fallback)
export function generateProblem(level = 'highschool', category = 'SAT/ACT Prep', subjects = [], salt = 0) {
  const staticList = getCachedStaticBankSync(category);
  if (staticList && staticList.length > 0) {
    const filtered =
      subjects && subjects.length > 0
        ? staticList.filter((p) => matchesSubjects(p, subjects, category))
        : staticList;
    const pool = filtered.length > 0 ? filtered : staticList;
    const item = pickRandom(pool);
    return { ...item, id: `${item.id}_${Date.now()}_${randInt(100, 999)}` };
  }

  if (level === 'foundations') {
    return generateMentalMath(category, subjects, salt);
  }
  return generateProceduralHighSchool(category);
}

export function generateProblemQueue(
  level = 'highschool',
  category = 'SAT/ACT Prep',
  count = 10,
  subjects = [],
  options = {}
) {
  const staticList = getCachedStaticBankSync(category);
  if (staticList && staticList.length > 0) {
    return buildQueueFromPool(staticList, {
      category,
      subjects,
      count,
      minDifficulty: options.minDifficulty ?? 1,
      maxDifficulty: options.maxDifficulty ?? 3
    });
  }

  const queue = [];
  for (let i = 0; i < count; i++) {
    const item = generateProblem(level, category, subjects, i);
    queue.push({ ...item, id: `${item.id}_${i}` });
  }
  return queue;
}

// ASYNC LAZY-LOADED QUEUE GENERATOR (code-splits each JSON bank)
export async function generateProblemQueueAsync(
  level = 'highschool',
  category = 'SAT/ACT Prep',
  count = 10,
  subjects = [],
  options = {}
) {
  if (level !== 'foundations') {
    const staticList = await loadStaticBank(category);
    if (staticList && staticList.length > 0) {
      return buildQueueFromPool(staticList, {
        category,
        subjects,
        count,
        minDifficulty: options.minDifficulty ?? 1,
        maxDifficulty: options.maxDifficulty ?? 3
      });
    }
  }

  const queue = [];
  for (let i = 0; i < count; i++) {
    const item = generateProblem(level, category, subjects, i);
    queue.push({ ...item, id: `${item.id}_${i}` });
  }
  return queue;
}
