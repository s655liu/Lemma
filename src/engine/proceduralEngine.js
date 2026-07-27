// Procedural Math Engine + Static JSON Problem Bank Loader for Math Lock

import satProblems from '../data/problems/sat_math.json';
import ibProblems from '../data/problems/ib_math.json';
import uniProblems from '../data/problems/uni_math.json';
import compProblems from '../data/problems/competition_math.json';

const randInt = (min, max) => Math.floor(Math.random() * (max - min + 1)) + min;
const pickRandom = (arr) => arr[Math.floor(Math.random() * arr.length)];

function shuffleOptions(correctAnswer, distractors) {
  const uniqueDistractors = Array.from(new Set(distractors.filter(d => d !== correctAnswer)));
  while (uniqueDistractors.length < 3) {
    const fallback = typeof correctAnswer === 'number' 
      ? (correctAnswer + randInt(1, 10))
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

// Combine all JSON banks into a central bank lookup
const STATIC_PROBLEM_BANK = {
  'SAT/ACT Prep': satProblems,
  'IB Math': ibProblems,
  'University Calculus': uniProblems.filter(p => p.category === 'University Calculus'),
  'Linear Algebra': uniProblems.filter(p => p.category === 'Linear Algebra'),
  'High School Competition (AMC/AIME)': compProblems.filter(p => p.category.includes('High School Competition')),
  'University Competition (Putnam/IMC)': compProblems.filter(p => p.category.includes('University Competition'))
};

// PROCEDURAL PROCEDURES FOR INFINITE DRILLS
function generateMentalMath() {
  const types = ['addition', 'multiplication', 'percentage', 'fraction'];
  const type = pickRandom(types);

  if (type === 'addition') {
    const a = randInt(15, 89);
    const b = randInt(14, 95);
    const ans = a + b;
    const distractors = [ans + 10, ans - 10, ans + 2, ans - 2];
    const { options, correctIndex } = shuffleOptions(ans.toString(), distractors.map(String));

    return {
      id: `mental_add_${Date.now()}_${randInt(100,999)}`,
      level: 'foundations',
      category: 'Mental Math',
      subject: 'Mental Drills',
      prompt: `Solve: ${a} + ${b}`,
      shortPrompt: `${a} + ${b} = ?`,
      options,
      correctIndex,
      correctAnswer: ans.toString(),
      explanation: `${a} + ${b} = ${ans}`
    };
  } else if (type === 'multiplication') {
    const a = randInt(6, 15);
    const b = randInt(7, 19);
    const ans = a * b;
    const distractors = [ans + a, ans - b, ans + 10, ans - 10];
    const { options, correctIndex } = shuffleOptions(ans.toString(), distractors.map(String));

    return {
      id: `mental_mult_${Date.now()}_${randInt(100,999)}`,
      level: 'foundations',
      category: 'Mental Math',
      subject: 'Mental Drills',
      prompt: `Evaluate: ${a} × ${b}`,
      shortPrompt: `${a} × ${b} = ?`,
      options,
      correctIndex,
      correctAnswer: ans.toString(),
      explanation: `${a} × ${b} = ${ans}`
    };
  } else if (type === 'percentage') {
    const pct = pickRandom([10, 15, 20, 25, 50]);
    const val = randInt(4, 24) * (pct === 15 ? 20 : 10);
    const ans = (pct / 100) * val;
    const distractors = [ans + (val * 0.05), ans * 2, Math.max(1, ans - 5)];
    const { options, correctIndex } = shuffleOptions(ans.toString(), distractors.map(String));

    return {
      id: `mental_pct_${Date.now()}_${randInt(100,999)}`,
      level: 'foundations',
      category: 'Mental Math',
      subject: 'Percentages',
      prompt: `What is ${pct}% of ${val}?`,
      shortPrompt: `${pct}% of ${val} = ?`,
      options,
      correctIndex,
      correctAnswer: ans.toString(),
      explanation: `${pct}% of ${val} = (${pct}/100) × ${val} = ${ans}`
    };
  } else {
    const n = randInt(2, 6);
    const d = randInt(n + 1, 9);
    const multiplier = randInt(2, 4);
    const numStr = `${n * multiplier}/${d * multiplier}`;
    const ans = `${n}/${d}`;
    const distractors = [`${n+1}/${d}`, `${n}/${d+1}`, `${n*2}/${d}`];
    const { options, correctIndex } = shuffleOptions(ans, distractors);

    return {
      id: `mental_frac_${Date.now()}_${randInt(100,999)}`,
      level: 'foundations',
      category: 'Mental Math',
      subject: 'Fractions',
      prompt: `Simplify the fraction: ${numStr}`,
      shortPrompt: `Simplify ${numStr}`,
      options,
      correctIndex,
      correctAnswer: ans,
      explanation: `Divide numerator and denominator by ${multiplier} to get ${ans}`
    };
  }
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
    id: `hs_proc_${Date.now()}_${randInt(100,999)}`,
    level: 'highschool',
    category: category || 'SAT/ACT Prep',
    subject: 'Linear Algebra / Equations',
    prompt: `If ${a}x + ${b} = ${c}, what is the value of x?`,
    shortPrompt: `${a}x + ${b} = ${c}, x = ?`,
    options,
    correctIndex,
    correctAnswer: ans.toString(),
    explanation: `${a}x = ${c} - ${b} = ${c - b} ⟹ x = ${x}`
  };
}

// HYBRID MAIN GENERATOR API
export function generateProblem(level = 'highschool', category = 'SAT/ACT Prep') {
  const staticList = STATIC_PROBLEM_BANK[category];
  if (staticList && staticList.length > 0) {
    const item = pickRandom(staticList);
    return { ...item, id: `${item.id}_${Date.now()}` };
  }

  if (level === 'foundations') {
    return generateMentalMath();
  }
  return generateProceduralHighSchool(category);
}

// GENERATE PROBLEM QUEUE FOR LOCKSCREEN TIMELINE
export function generateProblemQueue(level = 'highschool', category = 'SAT/ACT Prep', count = 10) {
  const queue = [];
  for (let i = 0; i < count; i++) {
    queue.push(generateProblem(level, category));
  }
  return queue;
}
