// Single source of truth for Lemma curriculum levels, tracks, focus topics, and difficulty labels.

export const LEVELS = [
  {
    id: 'foundations',
    name: 'Foundations & Drills',
    tag: 'Core Speed',
    description: 'Mental math drills, percentages, fractions, and rapid arithmetic shortcuts.',
    categories: ['Mental Math', 'Percentages', 'Fractions']
  },
  {
    id: 'highschool',
    name: 'High School & Exams',
    tag: 'Default',
    description: 'SAT/ACT prep, IB Math (AA/AI), AP Calculus, and AMC/AIME competitions.',
    categories: [
      'SAT/ACT Prep',
      'IB Math (AA/AI)',
      'AP Calculus',
      'High School Competition (AMC/AIME)'
    ]
  },
  {
    id: 'university',
    name: 'University & Higher Math',
    tag: 'Advanced',
    description: 'Calculus, Linear Algebra, Discrete Math, and Putnam/IMC competition tracks.',
    categories: [
      'University Calculus',
      'Linear Algebra',
      'Discrete Math',
      'University Competition (Putnam/IMC)'
    ]
  }
];

export const CATEGORIES_BY_LEVEL = Object.fromEntries(
  LEVELS.map((level) => [level.id, level.categories])
);

export const LEVEL_LABELS = Object.fromEntries(
  LEVELS.map((level) => [level.id, level.name])
);

export const SUBJECTS_BY_CATEGORY = {
  'Mental Math': ['Speed Addition', 'Multiplication Drills', 'Arithmetic Shortcuts'],
  Percentages: ['Quick % Calculations', 'Ratio & Proportions'],
  Fractions: ['Fraction Simplification', 'Equivalent Fractions'],
  'SAT/ACT Prep': [
    'Heart of Algebra',
    'Passport to Advanced Math',
    'Problem Solving & Data Analysis',
    'Geometry & Trigonometry'
  ],
  'IB Math (AA/AI)': [
    'Algebra & Logarithms',
    'Calculus & Optimization',
    'Vectors & Complex Numbers',
    'Trigonometry & Probability'
  ],
  'AP Calculus': ['Basic Derivatives', 'Limits & Continuity', 'Fundamental Theorem'],
  'High School Competition (AMC/AIME)': [
    'Geometry & Triangles',
    'Combinatorics & Number Theory',
    'Advanced Inequalities'
  ],
  'University Calculus': ['Integration Techniques', 'Partial Derivatives', 'Series & Sequences'],
  'Linear Algebra': ['Matrices & Determinants', 'Vector Dot Products', 'Eigenvalues'],
  'Discrete Math': ['Boolean Logic', 'Set Theory', 'Combinatorics'],
  'University Competition (Putnam/IMC)': [
    'Abstract Algebra & Matrices',
    'Coordinate Geometry & Conics',
    'Complex Analysis & Series'
  ]
};

export const DIFFICULTY_LABELS = {
  1: 'Standard',
  2: 'Hard',
  3: 'Challenge'
};

export function getDifficultyLabel(difficulty) {
  return DIFFICULTY_LABELS[difficulty] || null;
}

export function canonicalFocusTopic(subject = '', category = '') {
  if (category === 'SAT/ACT Prep') {
    if (subject === 'Geometry & Lines' || subject === 'Coordinate Geometry') {
      return 'Geometry & Trigonometry';
    }
    return subject;
  }

  if (category === 'IB Math (AA/AI)' || category === 'IB Math') {
    const lower = subject.toLowerCase();
    if (
      lower.includes('vector') ||
      lower.includes('complex') ||
      lower.includes('matric') ||
      lower.includes('determinant')
    ) {
      return 'Vectors & Complex Numbers';
    }
    if (
      lower.includes('calculus') ||
      lower.includes('optimization') ||
      lower.includes('differential')
    ) {
      return 'Calculus & Optimization';
    }
    if (
      lower.includes('trig') ||
      lower.includes('probab') ||
      lower.includes('stat') ||
      lower.includes('random variable') ||
      lower.includes('sector') ||
      lower.includes('circular')
    ) {
      return 'Trigonometry & Probability';
    }
    return 'Algebra & Logarithms';
  }

  return subject;
}

export function matchesSubjects(problem, selectedSubjects = [], category = '') {
  if (!Array.isArray(selectedSubjects) || selectedSubjects.length === 0) return true;
  const selectedSet = new Set(selectedSubjects.map((s) => s.trim().toLowerCase()));
  const direct = (problem.subject || '').trim().toLowerCase();
  if (selectedSet.has(direct)) return true;
  const canonical = canonicalFocusTopic(problem.subject, category).trim().toLowerCase();
  return selectedSet.has(canonical);
}
