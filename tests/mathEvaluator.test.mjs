import test from 'node:test';
import assert from 'node:assert/strict';
import {
  evaluateMathEquivalence,
  typesetMathToHtml,
  hasVisualDiagram
} from '../src/utils/mathEvaluator.js';

test('evaluateMathEquivalence matches exact, normalized, and equivalent answers', () => {
  assert.equal(evaluateMathEquivalence('5', '5'), true);
  assert.equal(evaluateMathEquivalence(' x = 5 ', '5'), true);
  assert.equal(evaluateMathEquivalence('1/3', '0.333', ['1/3']), true);
  assert.equal(evaluateMathEquivalence('2/6', '1/3'), true);
  assert.equal(evaluateMathEquivalence('0.5', '1/2'), true);
  assert.equal(evaluateMathEquivalence('ln( 2 )', 'ln(2)'), true);
  assert.equal(evaluateMathEquivalence('6pi', '6π'), true);
  assert.equal(evaluateMathEquivalence('−4', '-4'), true);
  assert.equal(evaluateMathEquivalence('2 × 3', '2*3'), true);
  assert.equal(evaluateMathEquivalence('y = 0.693', 'ln(2)', ['0.693', 'ln 2']), true);
});

test('evaluateMathEquivalence rejects algebraic expressions with matching leading digits', () => {
  assert.equal(evaluateMathEquivalence('2x', '2'), false);
  assert.equal(evaluateMathEquivalence('2x + 99', '2'), false);
  assert.equal(evaluateMathEquivalence('2pi', '2'), false);
  assert.equal(evaluateMathEquivalence('1/2x', '1/2'), false);
  assert.equal(evaluateMathEquivalence('3/0', '3'), false);
  assert.equal(evaluateMathEquivalence('', '5'), false);
  assert.equal(evaluateMathEquivalence('   ', '5'), false);
  assert.equal(evaluateMathEquivalence('4.99', '5'), false);
});

test('typesetMathToHtml stacks math fractions and ignores prose acronyms', () => {
  const fracHtml = typesetMathToHtml('Compute 3/4 + (x+1)/2');
  assert.match(fracHtml, /class="math-frac"/);
  assert.match(fracHtml, /class="math-frac-num">3<\/span>/);
  assert.match(fracHtml, /class="math-frac-den">4<\/span>/);
  assert.match(fracHtml, /class="math-frac-num">x\+1<\/span>/);

  const proseHtml = typesetMathToHtml('SAT/ACT and IB Math (AA/AI) and AMC/AIME');
  assert.doesNotMatch(proseHtml, /class="math-frac"/);
});

test('typesetMathToHtml formats superscripts, subscripts, integrals, and escapes HTML', () => {
  const html = typesetMathToHtml('∫_0^1 x^2 + a_n <script>alert(1)</script>');
  assert.match(html, /class="math-int">∫<\/span>/);
  assert.match(html, /<sub class="math-sub">0<\/sub>/);
  assert.match(html, /<sup class="math-sup">1<\/sup>/);
  assert.match(html, /<sup class="math-sup">2<\/sup>/);
  assert.match(html, /<sub class="math-sub">n<\/sub>/);
  assert.doesNotMatch(html, /<script>/);
  assert.match(html, /&lt;script&gt;/);
});

test('hasVisualDiagram detects diagram spec, svg, or flag', () => {
  assert.equal(hasVisualDiagram(null), false);
  assert.equal(hasVisualDiagram({ id: 'p1' }), false);
  assert.equal(hasVisualDiagram({ id: 'p2', hasDiagram: true }), true);
  assert.equal(hasVisualDiagram({ id: 'p3', diagram: { type: 'right_triangle' } }), true);
  assert.equal(hasVisualDiagram({ id: 'p4', diagramSvg: '<svg></svg>' }), true);
});
