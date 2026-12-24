import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import {
  LEVELS,
  CATEGORIES_BY_LEVEL,
  SUBJECTS_BY_CATEGORY,
  canonicalFocusTopic,
  matchesSubjects,
  getDifficultyLabel
} from '../src/data/curriculum.js';
import {
  buildQueueFromPool,
  generateProblemQueue
} from '../src/engine/proceduralEngine.js';
import { mapRowToProblem } from '../src/lib/problemRepository.js';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const PROBLEMS_DIR = path.resolve(__dirname, '../src/data/problems');

test('curriculum metadata maps every level category to focus topics', () => {
  assert.equal(LEVELS.length, 3);
  for (const level of LEVELS) {
    assert.deepEqual(CATEGORIES_BY_LEVEL[level.id], level.categories);
    for (const cat of level.categories) {
      assert.ok(Array.isArray(SUBJECTS_BY_CATEGORY[cat]), `Missing subjects for ${cat}`);
      assert.ok(SUBJECTS_BY_CATEGORY[cat].length >= 2, `Expected >=2 subjects for ${cat}`);
    }
  }
  assert.equal(getDifficultyLabel(1), 'Standard');
  assert.equal(getDifficultyLabel(2), 'Hard');
  assert.equal(getDifficultyLabel(3), 'Challenge');
  assert.equal(getDifficultyLabel(99), null);
});

test('canonicalFocusTopic and matchesSubjects normalize legacy SAT & IB subtopics', () => {
  assert.equal(
    canonicalFocusTopic('Geometry & Lines', 'SAT/ACT Prep'),
    'Geometry & Trigonometry'
  );
  assert.equal(
    canonicalFocusTopic('Vectors in 3D', 'IB Math (AA/AI)'),
    'Vectors & Complex Numbers'
  );
  assert.equal(
    canonicalFocusTopic('Differential Calculus', 'IB Math (AA/AI)'),
    'Calculus & Optimization'
  );
  assert.equal(
    canonicalFocusTopic('Discrete Random Variables', 'IB Math (AA/AI)'),
    'Trigonometry & Probability'
  );

  assert.equal(
    matchesSubjects({ subject: 'Coordinate Geometry' }, ['Geometry & Trigonometry'], 'SAT/ACT Prep'),
    true
  );
  assert.equal(
    matchesSubjects({ subject: 'Heart of Algebra' }, ['Geometry & Trigonometry'], 'SAT/ACT Prep'),
    false
  );
});

test('foundations procedural drills honor selected subjects and produce valid 4-option MCQs', () => {
  const queue = generateProblemQueue('foundations', 'Mental Math', 9, [
    'Speed Addition',
    'Multiplication Drills',
    'Arithmetic Shortcuts'
  ]);
  assert.equal(queue.length, 9);
  for (const q of queue) {
    assert.equal(q.level, 'foundations');
    assert.equal(q.options.length, 4);
    assert.equal(new Set(q.options).size, 4);
    assert.equal(q.options[q.correctIndex], q.correctAnswer);
  }
});

test('buildQueueFromPool filters by difficulty and guarantees a diagram problem when available', () => {
  const satBank = JSON.parse(fs.readFileSync(path.join(PROBLEMS_DIR, 'sat_math.json'), 'utf-8'));

  const hardQueue = buildQueueFromPool(satBank, {
    category: 'SAT/ACT Prep',
    count: 10,
    minDifficulty: 3,
    maxDifficulty: 3
  });
  assert.equal(hardQueue.length, 10);
  for (const item of hardQueue) {
    assert.equal(item.difficulty, 3);
  }

  const allQueue = buildQueueFromPool(satBank, {
    category: 'SAT/ACT Prep',
    count: 5
  });
  assert.equal(allQueue.length, 5);
  assert.ok(
    allQueue.some((p) => Boolean(p.diagram || p.diagramSvg || p.hasDiagram)),
    'Expected at least one diagram problem in SAT queue'
  );
});

test('mapRowToProblem converts snake_case PostgreSQL row into camelCase problem model', () => {
  const mapped = mapRowToProblem({
    id: 'sat_001',
    level: 'highschool',
    category: 'SAT/ACT Prep',
    subject: 'Heart of Algebra',
    difficulty: 2,
    prompt: 'If 2x = 6, find x.',
    short_prompt: '2x = 6, x = ?',
    options: ['1', '2', '3', '4'],
    correct_index: 2,
    correct_answer: '3',
    acceptable_answers: ['3'],
    explanation: 'Divide by 2.',
    has_diagram: false,
    diagram: null,
    diagram_svg: null
  });

  assert.equal(mapped.id, 'sat_001');
  assert.equal(mapped.shortPrompt, '2x = 6, x = ?');
  assert.equal(mapped.correctIndex, 2);
  assert.equal(mapped.correctAnswer, '3');
  assert.equal(mapped.difficulty, 2);
  assert.equal(mapped.hasDiagram, false);
});
