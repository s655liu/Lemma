import React from 'react';
import { sanitizeSvg } from '../utils/mathEvaluator';

/**
 * Reusable parametric vector diagram renderer for Chalk & Ledger (Web Simulator).
 * Renders structured JSON `diagram` specs with crisp `currentColor` strokes so they
 * adapt cleanly to both Warm Paper (Practice) and Obsidian OLED (Rich Notification / Home Widget).
 * Falls back to sanitized inline `diagramSvg` for legacy problems.
 */
export default function DiagramRenderer({ problem, className = '' }) {
  if (!problem) return null;

  if (problem.diagram) {
    return (
      <div className={className} role="img" aria-label={problem.diagram.alt || 'Problem diagram'}>
        <ParametricDiagramSvg spec={problem.diagram} />
      </div>
    );
  }

  if (problem.diagramSvg) {
    return (
      <div
        className={className}
        dangerouslySetInnerHTML={{ __html: sanitizeSvg(problem.diagramSvg) }}
      />
    );
  }

  return null;
}

function ParametricDiagramSvg({ spec }) {
  switch (spec.type) {
    case 'right_triangle':
      return <RightTriangleSvg spec={spec} />;
    case 'parabola_line':
      return <ParabolaLineSvg spec={spec} />;
    case 'circle_sector':
      return <CircleSectorSvg spec={spec} />;
    case 'parallel_transversal':
      return <ParallelTransversalSvg spec={spec} />;
    case 'coordinate_triangle':
      return <CoordinateTriangleSvg spec={spec} />;
    default:
      return null;
  }
}

function RightTriangleSvg({ spec }) {
  const [vTop, vRight, vCorner] = spec.vertices || ['A', 'B', 'C'];
  const legA = spec.legA ?? '6';
  const legB = spec.legB ?? '8';
  const hyp = spec.hypotenuse ?? '?';

  return (
    <svg viewBox="0 0 220 124" width="100%" height="104" xmlns="http://www.w3.org/2000/svg">
      <polygon
        points="42,102 184,102 42,22"
        fill="currentColor"
        fillOpacity="0.04"
        stroke="currentColor"
        strokeWidth="2"
        strokeLinejoin="round"
      />
      <rect
        x="42"
        y="90"
        width="12"
        height="12"
        fill="none"
        stroke="currentColor"
        strokeWidth="1.5"
      />
      <text x="27" y="106" fill="currentColor" fontSize="12" fontWeight="700">{vCorner}</text>
      <text x="190" y="106" fill="currentColor" fontSize="12" fontWeight="700">{vRight}</text>
      <text x="27" y="24" fill="currentColor" fontSize="12" fontWeight="700">{vTop}</text>
      <text x="24" y="66" fill="currentColor" opacity="0.72" fontSize="11.5" fontFamily="monospace">{legA}</text>
      <text x="108" y="118" fill="currentColor" opacity="0.72" fontSize="11.5" fontFamily="monospace">{legB}</text>
      <text x="118" y="54" fill="currentColor" fontSize="12" fontWeight="700" fontFamily="monospace">{hyp}</text>
    </svg>
  );
}

function ParabolaLineSvg({ spec }) {
  const xMinLabel = spec.xMinLabel ?? 'x = -1';
  const xMaxLabel = spec.xMaxLabel ?? 'x = 2';
  const curveLabel = spec.curveLabel ?? 'y = x²';
  const lineLabel = spec.lineLabel ?? 'y = x + 2';

  return (
    <svg viewBox="0 0 220 120" width="100%" height="104" xmlns="http://www.w3.org/2000/svg">
      {/* Axes */}
      <line x1="20" y1="98" x2="202" y2="98" stroke="currentColor" opacity="0.25" strokeWidth="1" />
      <line x1="88" y1="10" x2="88" y2="108" stroke="currentColor" opacity="0.25" strokeWidth="1" />

      {/* Shaded bounded area */}
      <path
        d="M 52,82 Q 106,128 160,36 L 52,82 Z"
        fill="currentColor"
        fillOpacity="0.14"
        stroke="none"
      />

      {/* Upward parabola y = x^2 */}
      <path
        d="M 30,58 Q 102,156 174,10"
        fill="none"
        stroke="currentColor"
        opacity="0.8"
        strokeWidth="1.8"
      />

      {/* Intersecting line y = x + 2 */}
      <line
        x1="28"
        y1="92"
        x2="178"
        y2="28"
        stroke="currentColor"
        strokeWidth="2"
      />

      {/* Intersection points */}
      <circle cx="52" cy="82" r="3.4" fill="currentColor" />
      <circle cx="160" cy="36" r="3.4" fill="currentColor" />

      <text x="26" y="112" fill="currentColor" opacity="0.78" fontSize="10" fontFamily="monospace">{xMinLabel}</text>
      <text x="150" y="24" fill="currentColor" opacity="0.78" fontSize="10" fontFamily="monospace">{xMaxLabel}</text>
      <text x="166" y="64" fill="currentColor" opacity="0.68" fontSize="10">{curveLabel}</text>
      <text x="98" y="42" fill="currentColor" opacity="0.68" fontSize="10">{lineLabel}</text>
    </svg>
  );
}

function CircleSectorSvg({ spec }) {
  const radiusLabel = spec.radius ?? '6';
  const angleDeg = spec.angleDeg ?? 60;
  const angleLabel = spec.angleLabel ?? `${angleDeg}°`;

  const cx = 110;
  const cy = 62;
  const r = 46;
  const rad = (angleDeg * Math.PI) / 180;
  const x2 = cx + r * Math.cos(-rad);
  const y2 = cy + r * Math.sin(-rad);
  const largeArc = angleDeg > 180 ? 1 : 0;

  const arcR = 16;
  const ax2 = cx + arcR * Math.cos(-rad);
  const ay2 = cy + arcR * Math.sin(-rad);

  const labelAngle = -rad / 2;
  const lx = cx + 27 * Math.cos(labelAngle);
  const ly = cy + 27 * Math.sin(labelAngle) + 4;

  return (
    <svg viewBox="0 0 220 124" width="100%" height="104" xmlns="http://www.w3.org/2000/svg">
      {/* Full circle outline */}
      <circle
        cx={cx}
        cy={cy}
        r={r}
        fill="none"
        stroke="currentColor"
        opacity="0.32"
        strokeWidth="1.4"
        strokeDasharray="3 3"
      />
      {/* Shaded sector */}
      <path
        d={`M ${cx},${cy} L ${cx + r},${cy} A ${r},${r} 0 ${largeArc},0 ${x2.toFixed(1)},${y2.toFixed(1)} Z`}
        fill="currentColor"
        fillOpacity="0.14"
        stroke="currentColor"
        strokeWidth="2"
        strokeLinejoin="round"
      />
      {/* Angle arc */}
      <path
        d={`M ${cx + arcR},${cy} A ${arcR},${arcR} 0 ${largeArc},0 ${ax2.toFixed(1)},${ay2.toFixed(1)}`}
        fill="none"
        stroke="currentColor"
        strokeWidth="1.4"
      />
      <circle cx={cx} cy={cy} r="2.6" fill="currentColor" />
      <text x={cx - 11} y={cy + 4} fill="currentColor" fontSize="11" fontWeight="700">O</text>
      <text x={cx + r / 2 - 4} y={cy + 14} fill="currentColor" opacity="0.78" fontSize="11" fontFamily="monospace">
        r = {radiusLabel}
      </text>
      <text x={lx} y={ly} fill="currentColor" fontSize="11" fontWeight="700" fontFamily="monospace">
        {angleLabel}
      </text>
    </svg>
  );
}

function ParallelTransversalSvg({ spec }) {
  const knownAngle = spec.knownAngle ?? '115°';
  const unknownLabel = spec.unknownLabel ?? 'x°';

  return (
    <svg viewBox="0 0 220 124" width="100%" height="104" xmlns="http://www.w3.org/2000/svg">
      {/* Parallel lines l and m */}
      <line x1="22" y1="38" x2="198" y2="38" stroke="currentColor" strokeWidth="2" />
      <line x1="22" y1="88" x2="198" y2="88" stroke="currentColor" strokeWidth="2" />

      {/* Parallel arrow chevrons */}
      <polyline points="42,34 48,38 42,42" fill="none" stroke="currentColor" strokeWidth="1.5" />
      <polyline points="42,84 48,88 42,92" fill="none" stroke="currentColor" strokeWidth="1.5" />

      {/* Transversal (intersects l at ~90, 38 and m at ~132, 88) */}
      <line x1="68" y1="12" x2="152" y2="112" stroke="currentColor" strokeWidth="1.8" />

      {/* Obtuse angle arc above line l, right of transversal */}
      <path d="M 104,38 A 14,14 0 0,0 81,27" fill="none" stroke="currentColor" strokeWidth="1.5" />
      {/* Acute angle arc below line m, right of transversal */}
      <path d="M 146,88 A 14,14 0 0,1 141,99" fill="none" stroke="currentColor" strokeWidth="1.5" />

      <text x="184" y="31" fill="currentColor" opacity="0.65" fontSize="11" fontStyle="italic">l</text>
      <text x="184" y="81" fill="currentColor" opacity="0.65" fontSize="11" fontStyle="italic">m</text>
      <text x="106" y="30" fill="currentColor" fontSize="11.5" fontWeight="700" fontFamily="monospace">{knownAngle}</text>
      <text x="150" y="105" fill="currentColor" fontSize="12" fontWeight="700" fontFamily="monospace">{unknownLabel}</text>
    </svg>
  );
}

function CoordinateTriangleSvg({ spec }) {
  const pointA = spec.pointA ?? '(0, 4)';
  const pointB = spec.pointB ?? '(6, 0)';

  return (
    <svg viewBox="0 0 220 124" width="100%" height="104" xmlns="http://www.w3.org/2000/svg">
      {/* Coordinate axes */}
      <line x1="30" y1="98" x2="198" y2="98" stroke="currentColor" opacity="0.35" strokeWidth="1.2" />
      <line x1="56" y1="14" x2="56" y2="112" stroke="currentColor" opacity="0.35" strokeWidth="1.2" />

      {/* Shaded triangle in Quadrant I */}
      <polygon
        points="56,98 56,30 166,98"
        fill="currentColor"
        fillOpacity="0.14"
        stroke="currentColor"
        strokeWidth="2"
        strokeLinejoin="round"
      />

      {/* Right angle mark at origin */}
      <rect x="56" y="88" width="10" height="10" fill="none" stroke="currentColor" strokeWidth="1.3" />

      {/* Plotted intercepts */}
      <circle cx="56" cy="30" r="3.4" fill="currentColor" />
      <circle cx="166" cy="98" r="3.4" fill="currentColor" />

      <text x="64" y="28" fill="currentColor" fontSize="11" fontWeight="700" fontFamily="monospace">{pointA}</text>
      <text x="150" y="114" fill="currentColor" fontSize="11" fontWeight="700" fontFamily="monospace">{pointB}</text>
      <text x="42" y="111" fill="currentColor" opacity="0.7" fontSize="10.5" fontFamily="monospace">O</text>
      <text x="190" y="92" fill="currentColor" opacity="0.6" fontSize="10.5" fontStyle="italic">x</text>
      <text x="44" y="22" fill="currentColor" opacity="0.6" fontSize="10.5" fontStyle="italic">y</text>
    </svg>
  );
}
