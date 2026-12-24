import DOMPurify from 'dompurify';

// 1. SMART MATHEMATICAL EQUIVALENCE CHECKER
const STRICT_NUMBER_RE = /^[+-]?(?:\d+(?:\.\d*)?|\.\d+)$/;

function normalizeMathAnswer(str) {
  return (str ?? '')
    .toString()
    .trim()
    .toLowerCase()
    .replace(/\s+/g, '')
    .replace(/[−–]/g, '-')
    .replace(/π/g, 'pi')
    .replace(/×/g, '*');
}

function stripVariablePrefix(str) {
  return str.replace(/^[a-z]=/i, '');
}

function parseStrictNumericValue(str) {
  if (!str) return null;
  if (str.includes('/')) {
    const parts = str.split('/');
    if (parts.length === 2 && STRICT_NUMBER_RE.test(parts[0]) && STRICT_NUMBER_RE.test(parts[1])) {
      const num = Number(parts[0]);
      const den = Number(parts[1]);
      if (Number.isFinite(num) && Number.isFinite(den) && den !== 0) {
        return num / den;
      }
    }
    return null;
  }
  if (!STRICT_NUMBER_RE.test(str)) return null;
  const num = Number(str);
  return Number.isFinite(num) ? num : null;
}

export function evaluateMathEquivalence(userStr, correctStr, acceptableList = []) {
  if (!userStr || typeof userStr !== 'string') return false;

  const cleanUser = normalizeMathAnswer(userStr);
  if (!cleanUser) return false;
  const cleanCorrect = normalizeMathAnswer(correctStr);

  if (cleanUser === cleanCorrect) return true;

  const normAcceptable = acceptableList.map((a) => normalizeMathAnswer(a));
  if (normAcceptable.includes(cleanUser)) return true;

  const strippedUser = stripVariablePrefix(cleanUser);
  const strippedCorrect = stripVariablePrefix(cleanCorrect);

  if (strippedUser === strippedCorrect) return true;
  if (normAcceptable.some((acc) => stripVariablePrefix(acc) === strippedUser)) return true;

  const userNum = parseStrictNumericValue(strippedUser);
  if (userNum === null) return false;

  const correctNum = parseStrictNumericValue(strippedCorrect);
  if (correctNum !== null && Math.abs(userNum - correctNum) < 0.005) {
    return true;
  }

  for (const acc of normAcceptable) {
    const accNum = parseStrictNumericValue(stripVariablePrefix(acc));
    if (accNum !== null && Math.abs(userNum - accNum) < 0.005) {
      return true;
    }
  }

  return false;
}

// 2. MATH TYPESETTER: True HTML <sup>, <sub>, nested exponents, integral bounds, and stacked vertical fractions
const UNICODE_SUP = {
  '⁰': '0', '¹': '1', '²': '2', '³': '3', '⁴': '4',
  '⁵': '5', '⁶': '6', '⁷': '7', '⁸': '8', '⁹': '9',
  '⁺': '+', '⁻': '−', '⁽': '(', '⁾': ')',
  'ⁿ': 'n', 'ⁱ': 'i', 'ʳ': 'r', 'ˣ': 'x'
};

const UNICODE_SUB = {
  '₀': '0', '₁': '1', '₂': '2', '₃': '3', '₄': '4',
  '₅': '5', '₆': '6', '₇': '7', '₈': '8', '₉': '9',
  '₊': '+', '₋': '−', '₍': '(', '₎': ')',
  'ₐ': 'a', 'ₑ': 'e', 'ₒ': 'o', 'ₓ': 'x',
  'ₕ': 'h', 'ₖ': 'k', 'ₗ': 'l', 'ₘ': 'm',
  'ₙ': 'n', 'ₚ': 'p', 'ₛ': 's', 'ₜ': 't', 'ᵣ': 'r'
};

const SUP_SUB_RE = '[⁰¹²³⁴⁵⁶⁷⁸⁹⁺⁻⁽⁾ⁿⁱʳˣ₀₁₂₃₄₅₆₇₈₉₊₋₍₎ₐₑₒₓₕₖₗₘₙₚₛₜᵣ]';

// Matches a compact math atom (numbers, powers like 3⁴ or 2^5, single-letter/Greek variables,
// differentials dy/dx or dV/dt, radicals √5, or powers like x², 2π, 3x³, e^x)
// while rejecting multi-letter prose/acronyms (SAT, ACT, AA, AI, AMC).
const SIMPLE_MATH_ATOM_RE = new RegExp(
  `^(?:√)?(?:\\d+(?:\\.\\d+)?(?:(?:\\^(?:\\([^)]+\\)|\\{[^}]+\\}|[a-zA-Z0-9]+)|${SUP_SUB_RE}+)|[a-zπθσμλ](?:\\^(?:\\([^)]+\\)|\\{[^}]+\\}|[a-zA-Z0-9]+)|${SUP_SUB_RE}+)?)?|[d∂][a-zA-Z](?:${SUP_SUB_RE}+)?|[a-zπθσμλ](?:\\^(?:\\([^)]+\\)|\\{[^}]+\\}|[a-zA-Z0-9]+)|_(?:\\([^)]+\\)|\\{[^}]+\\}|[a-zA-Z0-9]+)|${SUP_SUB_RE}+)?)$`
);

function escapeHtml(str) {
  return str
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;');
}

function findMatchingClose(chars, openIndex, openChar, closeChar) {
  let depth = 0;
  for (let idx = openIndex; idx < chars.length; idx++) {
    if (chars[idx] === openChar) depth++;
    else if (chars[idx] === closeChar) {
      depth--;
      if (depth === 0) return idx;
    }
  }
  return -1;
}

function findMatchingOpen(chars, closeIndex, openChar, closeChar) {
  let depth = 0;
  for (let idx = closeIndex; idx >= 0; idx--) {
    if (chars[idx] === closeChar) depth++;
    else if (chars[idx] === openChar) {
      depth--;
      if (depth === 0) return idx;
    }
  }
  return -1;
}

function isGroupedMathExpr(str) {
  if (!str || str.length > 28) return false;
  // Reject prose phrases containing 3+ consecutive letters that aren't standard math functions
  const words = str.match(/[a-zA-Z]{3,}/g) || [];
  const mathFuncs = new Set(['sin', 'cos', 'tan', 'sec', 'csc', 'cot', 'log', 'exp', 'sqrt', 'det']);
  for (const w of words) {
    if (!mathFuncs.has(w.toLowerCase())) return false;
  }
  return /[0-9a-zA-Zπθ√]/.test(str);
}

function stripOuterParens(str) {
  if (str.length >= 2 && str[0] === '(' && str[str.length - 1] === ')') {
    const chars = Array.from(str);
    if (findMatchingClose(chars, 0, '(', ')') === chars.length - 1) {
      return str.slice(1, -1).trim();
    }
  }
  return str;
}

/**
 * Extracts a math operand immediately to the left of `endIdx` (inclusive).
 * Returns `{ start, raw, grouped }` or `null` if the preceding text is not a math operand.
 */
function scanLeftOperand(chars, endIdx) {
  if (endIdx < 0) return null;
  const ch = chars[endIdx];

  // Case 1: Parenthesized group `(...)` or `√(...)`
  if (ch === ')') {
    const openIdx = findMatchingOpen(chars, endIdx, '(', ')');
    if (openIdx === -1) return null;
    let start = openIdx;
    if (start > 0 && chars[start - 1] === '√') {
      start -= 1;
    }
    const inner = chars.slice(openIdx + 1, endIdx).join('');
    if (!isGroupedMathExpr(inner)) return null;
    return {
      start,
      raw: chars.slice(start, endIdx + 1).join(''),
      grouped: true,
      canUnwrap: start === openIdx
    };
  }

  // Case 2: Absolute value group `|...|`
  if (ch === '|') {
    let openIdx = endIdx - 1;
    while (openIdx >= 0 && chars[openIdx] !== '|') openIdx--;
    if (openIdx < 0) return null;
    const inner = chars.slice(openIdx + 1, endIdx).join('');
    if (!isGroupedMathExpr(inner)) return null;
    return {
      start: openIdx,
      raw: chars.slice(openIdx, endIdx + 1).join(''),
      grouped: true,
      canUnwrap: false
    };
  }

  // Case 3: Contiguous atom token (numbers, variables, exponents, radicals)
  let start = endIdx;
  while (start >= 0 && !/[\s,;=+−–—<>[\]{}():•·×÷⟹⇒]/.test(chars[start]) && chars[start] !== '/') {
    // Keep unary minus outside the fraction bar (`-1/2` -> `−` + `1/2`), stop before `-`
    if (chars[start] === '-') break;
    start--;
  }
  start += 1;
  if (start > endIdx) return null;

  const token = chars.slice(start, endIdx + 1).join('');
  if (!SIMPLE_MATH_ATOM_RE.test(token)) return null;
  return { start, raw: token, grouped: false, canUnwrap: false };
}

/**
 * Extracts a math operand immediately starting at `startIdx`.
 * Returns `{ end, raw, grouped }` (end is exclusive) or `null`.
 */
function scanRightOperand(chars, startIdx) {
  if (startIdx >= chars.length) return null;
  const ch = chars[startIdx];

  // Case 1: Parenthesized group `(...)`
  if (ch === '(') {
    const closeIdx = findMatchingClose(chars, startIdx, '(', ')');
    if (closeIdx === -1) return null;
    const inner = chars.slice(startIdx + 1, closeIdx).join('');
    if (!isGroupedMathExpr(inner)) return null;
    // Include trailing exponent on parenthesized denominator, e.g. `(x-1)²`
    let end = closeIdx + 1;
    while (end < chars.length && UNICODE_SUP[chars[end]]) end++;
    return {
      end,
      raw: chars.slice(startIdx, end).join(''),
      grouped: true,
      canUnwrap: end === closeIdx + 1
    };
  }

  // Case 2: Radical with parens `√(...)`
  if (ch === '√' && startIdx + 1 < chars.length && chars[startIdx + 1] === '(') {
    const closeIdx = findMatchingClose(chars, startIdx + 1, '(', ')');
    if (closeIdx === -1) return null;
    const inner = chars.slice(startIdx + 2, closeIdx).join('');
    if (!isGroupedMathExpr(inner)) return null;
    return {
      end: closeIdx + 1,
      raw: chars.slice(startIdx, closeIdx + 1).join(''),
      grouped: true,
      canUnwrap: false
    };
  }

  // Case 3: Absolute value `|...|`
  if (ch === '|') {
    let closeIdx = startIdx + 1;
    while (closeIdx < chars.length && chars[closeIdx] !== '|') closeIdx++;
    if (closeIdx >= chars.length) return null;
    const inner = chars.slice(startIdx + 1, closeIdx).join('');
    if (!isGroupedMathExpr(inner)) return null;
    return {
      end: closeIdx + 1,
      raw: chars.slice(startIdx, closeIdx + 1).join(''),
      grouped: true,
      canUnwrap: false
    };
  }

  // Case 3.5: Math function call `sin(...)`, `cos(...)`, `tan(...)`, `ln(...)`, `log(...)`
  const funcMatch = chars.slice(startIdx, Math.min(chars.length, startIdx + 8)).join('').match(/^(sin|cos|tan|sec|csc|cot|ln|log|exp|sqrt)\(/);
  if (funcMatch) {
    const parenIdx = startIdx + funcMatch[1].length;
    const closeIdx = findMatchingClose(chars, parenIdx, '(', ')');
    if (closeIdx !== -1) {
      const inner = chars.slice(parenIdx + 1, closeIdx).join('');
      if (isGroupedMathExpr(inner)) {
        let end = closeIdx + 1;
        while (end < chars.length && UNICODE_SUP[chars[end]]) end++;
        return {
          end,
          raw: chars.slice(startIdx, end).join(''),
          grouped: true,
          canUnwrap: false
        };
      }
    }
  }

  // Case 4: Contiguous atom token
  let end = startIdx;
  while (end < chars.length && !/[\s,;=+−–—<>[\]{}():•·×÷⟹⇒.?]/.test(chars[end]) && chars[end] !== '/') {
    if (chars[end] === '-') break;
    end++;
  }
  if (end <= startIdx) return null;

  const token = chars.slice(startIdx, end).join('');
  if (!SIMPLE_MATH_ATOM_RE.test(token)) return null;
  return { end, raw: token, grouped: false, canUnwrap: false };
}

/**
 * Splits `rawText` into `{ type: 'text', value }` and `{ type: 'frac', num, den }` segments.
 */
function splitFractions(rawText) {
  const chars = Array.from(rawText);
  const matches = [];
  let i = 0;

  while (i < chars.length) {
    if (chars[i] === '/') {
      let leftEnd = i - 1;
      let hadSpaces = false;
      while (leftEnd >= 0 && chars[leftEnd] === ' ') {
        hadSpaces = true;
        leftEnd--;
      }

      let rightStart = i + 1;
      while (rightStart < chars.length && chars[rightStart] === ' ') {
        hadSpaces = true;
        rightStart++;
      }

      const leftOp = scanLeftOperand(chars, leftEnd);
      const rightOp = scanRightOperand(chars, rightStart);

      // Avoid converting spaced prose slashes unless at least one side is grouped/radical/numeric
      const validSpaced =
        !hadSpaces ||
        (leftOp && rightOp && (leftOp.grouped || rightOp.grouped || /\d|√/.test(leftOp.raw) || /\d|√/.test(rightOp.raw)));

      const prevEnd = matches.length > 0 ? matches[matches.length - 1].end : 0;

      if (leftOp && rightOp && validSpaced && leftOp.start >= prevEnd) {
        const num = leftOp.canUnwrap ? stripOuterParens(leftOp.raw) : leftOp.raw;
        const den = rightOp.canUnwrap ? stripOuterParens(rightOp.raw) : rightOp.raw;
        matches.push({
          start: leftOp.start,
          end: rightOp.end,
          num,
          den
        });
        i = rightOp.end;
        continue;
      }
    }
    i++;
  }

  if (matches.length === 0) {
    return [{ type: 'text', value: rawText }];
  }

  const segments = [];
  let cursor = 0;
  for (const m of matches) {
    if (m.start > cursor) {
      segments.push({ type: 'text', value: chars.slice(cursor, m.start).join('') });
    }
    segments.push({ type: 'frac', num: m.num, den: m.den });
    cursor = m.end;
  }
  if (cursor < chars.length) {
    segments.push({ type: 'text', value: chars.slice(cursor).join('') });
  }
  return segments;
}

function extractScriptToken(chars, start, allowMultiCharIdentifier) {
  if (start >= chars.length) return { content: '', nextIndex: start };
  const first = chars[start];

  if (first === '{') {
    const endIdx = findMatchingClose(chars, start, '{', '}');
    if (endIdx !== -1) {
      return { content: chars.slice(start + 1, endIdx).join(''), nextIndex: endIdx + 1 };
    }
  }

  if (first === '(') {
    const endIdx = findMatchingClose(chars, start, '(', ')');
    if (endIdx !== -1) {
      return { content: chars.slice(start + 1, endIdx).join(''), nextIndex: endIdx + 1 };
    }
  }

  if (first === '∞') {
    return { content: '∞', nextIndex: start + 1 };
  }

  let end = start;
  if (/[0-9]/.test(first)) {
    while (end < chars.length && /[0-9]/.test(chars[end])) end++;
  } else if (/[a-zA-Z]/.test(first)) {
    if (allowMultiCharIdentifier) {
      while (end < chars.length && /[a-zA-Z0-9]/.test(chars[end])) end++;
    } else {
      end = start + 1;
    }
  }

  return { content: chars.slice(start, end).join(''), nextIndex: end };
}

function typesetScriptsOnly(rawText) {
  const chars = Array.from(rawText);
  let out = '';
  let i = 0;

  while (i < chars.length) {
    const ch = chars[i];

    if (ch === '∫') {
      out += '<span class="math-int">∫</span>';
      i++;
      continue;
    }

    if (ch === '^' && i + 1 < chars.length) {
      const { content, nextIndex } = extractScriptToken(chars, i + 1, true);
      if (content) {
        out += `<sup class="math-sup">${typesetMathToHtml(content, false)}</sup>`;
        i = nextIndex;
        continue;
      }
    }

    if (ch === '_' && i + 1 < chars.length) {
      const { content, nextIndex } = extractScriptToken(chars, i + 1, false);
      if (content) {
        out += `<sub class="math-sub">${typesetMathToHtml(content, false)}</sub>`;
        i = nextIndex;
        continue;
      }
    }

    if (UNICODE_SUP[ch]) {
      let decoded = '';
      while (i < chars.length && UNICODE_SUP[chars[i]]) {
        decoded += UNICODE_SUP[chars[i]];
        i++;
      }
      out += `<sup class="math-sup">${escapeHtml(decoded)}</sup>`;
      continue;
    }

    if (UNICODE_SUB[ch]) {
      let decoded = '';
      while (i < chars.length && UNICODE_SUB[chars[i]]) {
        decoded += UNICODE_SUB[chars[i]];
        i++;
      }
      out += `<sub class="math-sub">${escapeHtml(decoded)}</sub>`;
      continue;
    }

    out += escapeHtml(ch);
    i++;
  }

  return out;
}

export function typesetMathToHtml(rawText, allowFractions = true) {
  if (!allowFractions || !rawText.includes('/')) {
    return typesetScriptsOnly(rawText);
  }

  const segments = splitFractions(rawText);
  return segments
    .map((seg) => {
      if (seg.type === 'frac') {
        const numHtml = typesetScriptsOnly(seg.num);
        const denHtml = typesetScriptsOnly(seg.den);
        return `<span class="math-frac"><span class="math-frac-num">${numHtml}</span><span class="math-frac-den">${denHtml}</span></span>`;
      }
      return typesetScriptsOnly(seg.value);
    })
    .join('');
}

export function renderFormattedPrompt(promptText) {
  if (promptText === null || promptText === undefined || promptText === '') return '';
  const html = typesetMathToHtml(String(promptText), true);
  return DOMPurify.sanitize(html, {
    ALLOWED_TAGS: ['sup', 'sub', 'span'],
    ALLOWED_ATTR: ['class']
  });
}

// 3. SVG SANITIZER: Sanitizes vector SVG diagrams before rendering
export function sanitizeSvg(svgContent) {
  if (!svgContent) return '';
  return DOMPurify.sanitize(svgContent, { USE_PROFILES: { svg: true, svgFilters: true } });
}

/**
 * Returns true when a problem includes a visual figure (structured parametric diagram or inline SVG).
 */
export function hasVisualDiagram(problem) {
  if (!problem) return false;
  return Boolean(problem.diagram || problem.diagramSvg || problem.hasDiagram);
}
