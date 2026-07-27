import DOMPurify from 'dompurify';

// 1. SMART MATHEMATICAL EQUIVALENCE CHECKER
export function evaluateMathEquivalence(userStr, correctStr, acceptableList = []) {
  if (!userStr || typeof userStr !== 'string') return false;

  const cleanUser = userStr.trim().toLowerCase();
  const cleanCorrect = (correctStr || '').toString().trim().toLowerCase();

  // Exact or normalized string match
  if (cleanUser === cleanCorrect) return true;

  // Check acceptable list
  const normAcceptable = acceptableList.map(a => a.toString().trim().toLowerCase());
  if (normAcceptable.includes(cleanUser)) return true;

  // Strip 'x=' or 'y=' prefixes if present
  const stripPrefix = (str) => str.replace(/^[a-z]\s*=\s*/i, '').trim();
  const strippedUser = stripPrefix(cleanUser);
  const strippedCorrect = stripPrefix(cleanCorrect);

  if (strippedUser === strippedCorrect) return true;

  // Numerical & Fraction Equivalence (Möbius Style)
  const parseVal = (str) => {
    // Check if fraction (e.g. '1/3', '2/6', '5/2', '10/4', '-12/3')
    if (str.includes('/')) {
      const parts = str.split('/');
      if (parts.length === 2) {
        const num = parseFloat(parts[0]);
        const den = parseFloat(parts[1]);
        if (!isNaN(num) && !isNaN(den) && den !== 0) {
          return num / den;
        }
      }
    }
    const num = parseFloat(str);
    return isNaN(num) ? null : num;
  };

  const userNum = parseVal(strippedUser);
  const correctNum = parseVal(strippedCorrect);

  if (userNum !== null && correctNum !== null) {
    // Compare numeric values with floating point tolerance
    const diff = Math.abs(userNum - correctNum);
    if (diff < 0.005) return true;
  }

  // Compare against numeric values in acceptable answers
  for (const acc of acceptableList) {
    const accNum = parseVal(stripPrefix(acc.toString().trim().toLowerCase()));
    if (userNum !== null && accNum !== null) {
      if (Math.abs(userNum - accNum) < 0.005) return true;
    }
  }

  return false;
}

// 2. MATH FORMATTER: Converts carets (e.g., e^(2x), x^2) into clean HTML superscripts <sup> safely sanitized
export function renderFormattedPrompt(promptText) {
  if (!promptText) return '';

  // Replace e^(expression) -> e<sup>expression</sup>
  // Replace letter/number^number or letter/number^(expression) -> base<sup>exp</sup>
  let formatted = promptText
    .replace(/e\^\(([^)]+)\)/g, 'e<sup>$1</sup>')
    .replace(/e\^([a-zA-Z0-9]+)/g, 'e<sup>$1</sup>')
    .replace(/([a-zA-Z0-9)]+)\^\(([^)]+)\)/g, '$1<sup>$2</sup>')
    .replace(/([a-zA-Z0-9)]+)\^([a-zA-Z0-9]+)/g, '$1<sup>$2</sup>')
    .replace(/x²/g, 'x<sup>2</sup>')
    .replace(/x³/g, 'x<sup>3</sup>');

  return DOMPurify.sanitize(formatted);
}

// 3. SVG SANITIZER: Sanitizes vector SVG diagrams before rendering
export function sanitizeSvg(svgContent) {
  if (!svgContent) return '';
  return DOMPurify.sanitize(svgContent, { USE_PROFILES: { svg: true, svgFilters: true } });
}

