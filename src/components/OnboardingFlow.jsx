import React, { useState } from 'react';
import { ArrowLeft, ArrowRight, Check } from 'lucide-react';

const LEVELS = [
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
    categories: ['SAT/ACT Prep', 'IB Math (AA/AI)', 'AP Calculus', 'High School Competition (AMC/AIME)']
  },
  {
    id: 'university',
    name: 'University & Higher Math',
    tag: 'Advanced',
    description: 'Calculus, Linear Algebra, Discrete Math, and Putnam/IMC competition tracks.',
    categories: ['University Calculus', 'Linear Algebra', 'Discrete Math', 'University Competition (Putnam/IMC)']
  }
];

const CATEGORY_SUBJECTS = {
  'Mental Math': ['Speed Addition', 'Multiplication Drills', 'Arithmetic Shortcuts'],
  'Percentages': ['Quick % Calculations', 'Ratio & Proportions'],
  'Fractions': ['Fraction Simplification', 'Equivalent Fractions'],
  'SAT/ACT Prep': ['Heart of Algebra', 'Passport to Advanced Math', 'Problem Solving & Data Analysis', 'Geometry & Trigonometry'],
  'IB Math (AA/AI)': ['Algebra & Logarithms', 'Calculus & Optimization', 'Vectors & Complex Numbers', 'Trigonometry & Probability'],
  'AP Calculus': ['Basic Derivatives', 'Limits & Continuity', 'Fundamental Theorem'],
  'High School Competition (AMC/AIME)': ['Geometry & Triangles', 'Combinatorics & Number Theory', 'Advanced Inequalities'],
  'University Calculus': ['Integration Techniques', 'Partial Derivatives', 'Series & Sequences'],
  'Linear Algebra': ['Matrices & Determinants', 'Vector Dot Products', 'Eigenvalues'],
  'Discrete Math': ['Boolean Logic', 'Set Theory', 'Combinatorics'],
  'University Competition (Putnam/IMC)': ['Abstract Algebra & Matrices', 'Coordinate Geometry & Conics', 'Complex Analysis & Series']
};

const CADENCE_OPTIONS = [
  { hours: 3, label: 'Every 3 hours', subtext: '8 problems/day — intensive battery-safe ceiling' },
  { hours: 6, label: 'Every 6 hours', subtext: '4 problems/day — steady daily rotation' },
  { hours: 12, label: 'Every 12 hours', tag: 'Default', subtext: '2 problems/day — morning and evening glance' },
  { hours: 24, label: 'Every 24 hours', subtext: '1 problem/day — single focused daily challenge' }
];

const STEP_LABELS = [
  'Education level',
  'Curriculum track',
  'Focus topics',
  'Refresh cadence'
];

export default function OnboardingFlow({ onComplete }) {
  const [step, setStep] = useState(1);
  const [selectedLevel, setSelectedLevel] = useState('highschool');
  const [selectedCategory, setSelectedCategory] = useState('SAT/ACT Prep');
  const [selectedSubjects, setSelectedSubjects] = useState(['Heart of Algebra']);
  const [selectedCadence, setSelectedCadence] = useState(12);

  const activeLevelData = LEVELS.find((l) => l.id === selectedLevel);
  const availableCategories = activeLevelData ? activeLevelData.categories : [];
  const availableSubjects = CATEGORY_SUBJECTS[selectedCategory] || [];

  const toggleSubject = (sub) => {
    if (selectedSubjects.includes(sub)) {
      if (selectedSubjects.length > 1) {
        setSelectedSubjects(selectedSubjects.filter((s) => s !== sub));
      }
    } else {
      setSelectedSubjects([...selectedSubjects, sub]);
    }
  };

  const handleNextStep = () => {
    if (step === 1) {
      if (!availableCategories.includes(selectedCategory)) {
        const firstCat = availableCategories[0];
        setSelectedCategory(firstCat);
        setSelectedSubjects([CATEGORY_SUBJECTS[firstCat][0]]);
      }
      setStep(2);
    } else if (step === 2) {
      if (!selectedSubjects.some((s) => availableSubjects.includes(s))) {
        setSelectedSubjects([availableSubjects[0]]);
      }
      setStep(3);
    } else if (step === 3) {
      setStep(4);
    } else {
      onComplete({
        level: selectedLevel,
        category: selectedCategory,
        subjects: selectedSubjects,
        refreshIntervalHours: selectedCadence
      });
    }
  };

  return (
    <div className="onboarding-wrap">
      <div className="onboarding-brand">
        <span className="brand-mark" aria-hidden="true">∑</span>
        <span className="brand-wordmark">Lemma</span>
      </div>

      <section className="onboarding-sheet" aria-label="Initial setup">
        <div className="onboarding-progress-meta">
          <span className="mono-meta">Step 0{step} / 04</span>
          <span className="onboarding-step-name">{STEP_LABELS[step - 1]}</span>
        </div>

        <div className="progress-track" role="progressbar" aria-valuenow={step} aria-valuemin={1} aria-valuemax={4}>
          <div className="progress-fill" style={{ width: `${(step / 4) * 100}%` }} />
        </div>

        {step === 1 && (
          <div className="onboarding-body">
            <h1 className="editorial-heading">Choose your math level</h1>
            <p className="body-lead">
              Lemma surfaces one focused problem directly on your phone lock screen at the interval you set.
            </p>

            <div className="choice-stack">
              {LEVELS.map((lvl) => {
                const active = selectedLevel === lvl.id;
                return (
                  <button
                    key={lvl.id}
                    type="button"
                    aria-pressed={active}
                    className={`choice-row ${active ? 'is-selected' : ''}`}
                    onClick={() => setSelectedLevel(lvl.id)}
                  >
                    <div className="choice-row-main">
                      <div className="choice-row-top">
                        <span className="choice-title">{lvl.name}</span>
                        {lvl.tag && <span className="choice-tag">{lvl.tag}</span>}
                      </div>
                      <p className="choice-desc">{lvl.description}</p>
                    </div>
                    <span className="choice-radio" aria-hidden="true">
                      {active && <Check size={14} strokeWidth={2.5} />}
                    </span>
                  </button>
                );
              })}
            </div>
          </div>
        )}

        {step === 2 && (
          <div className="onboarding-body">
            <h1 className="editorial-heading">Pick your primary track</h1>
            <p className="body-lead">
              Select the exam, course, or competition stream queued to your lock screen widget.
            </p>

            <div className="choice-stack">
              {availableCategories.map((cat) => {
                const active = selectedCategory === cat;
                const topicPreview = (CATEGORY_SUBJECTS[cat] || []).join(' · ');
                return (
                  <button
                    key={cat}
                    type="button"
                    aria-pressed={active}
                    className={`choice-row ${active ? 'is-selected' : ''}`}
                    onClick={() => setSelectedCategory(cat)}
                  >
                    <div className="choice-row-main">
                      <span className="choice-title">{cat}</span>
                      <p className="choice-desc">{topicPreview}</p>
                    </div>
                    <span className="choice-radio" aria-hidden="true">
                      {active && <Check size={14} strokeWidth={2.5} />}
                    </span>
                  </button>
                );
              })}
            </div>
          </div>
        )}

        {step === 3 && (
          <div className="onboarding-body">
            <h1 className="editorial-heading">Select focus topics</h1>
            <p className="body-lead">
              Choose one or more areas to prioritize inside <strong>{selectedCategory}</strong>.
            </p>

            <div className="topic-grid">
              {availableSubjects.map((sub) => {
                const active = selectedSubjects.includes(sub);
                return (
                  <button
                    key={sub}
                    type="button"
                    aria-pressed={active}
                    className={`topic-toggle ${active ? 'is-selected' : ''}`}
                    onClick={() => toggleSubject(sub)}
                  >
                    <span className="topic-check" aria-hidden="true">
                      {active && <Check size={13} strokeWidth={2.5} />}
                    </span>
                    <span>{sub}</span>
                  </button>
                );
              })}
            </div>
          </div>
        )}

        {step === 4 && (
          <div className="onboarding-body">
            <h1 className="editorial-heading">Set refresh cadence</h1>
            <p className="body-lead">
              How often your lock screen timeline swaps to a new problem. Minimum is 3 hours to preserve battery budget.
            </p>

            <div className="choice-stack">
              {CADENCE_OPTIONS.map((opt) => {
                const active = selectedCadence === opt.hours;
                return (
                  <button
                    key={opt.hours}
                    type="button"
                    aria-pressed={active}
                    className={`choice-row ${active ? 'is-selected' : ''}`}
                    onClick={() => setSelectedCadence(opt.hours)}
                  >
                    <div className="choice-row-main">
                      <div className="choice-row-top">
                        <span className="choice-title">{opt.label}</span>
                        {opt.tag && <span className="choice-tag">{opt.tag}</span>}
                      </div>
                      <p className="choice-desc">{opt.subtext}</p>
                    </div>
                    <span className="choice-radio" aria-hidden="true">
                      {active && <Check size={14} strokeWidth={2.5} />}
                    </span>
                  </button>
                );
              })}
            </div>
          </div>
        )}

        <footer className="onboarding-footer">
          {step > 1 ? (
            <button type="button" className="btn btn-secondary" onClick={() => setStep(step - 1)}>
              <ArrowLeft size={15} strokeWidth={1.9} aria-hidden="true" />
              <span>Back</span>
            </button>
          ) : (
            <span />
          )}

          <button type="button" className="btn btn-primary" onClick={handleNextStep}>
            <span>{step === 4 ? 'Launch Lock Screen' : 'Continue'}</span>
            <ArrowRight size={15} strokeWidth={1.9} aria-hidden="true" />
          </button>
        </footer>
      </section>
    </div>
  );
}
