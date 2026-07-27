import React, { useState } from 'react';

const LEVELS = [
  {
    id: 'foundations',
    name: 'Foundations & Drills',
    badge: 'General',
    description: 'Mental math speed tricks, fractions, percentages, arithmetic.',
    categories: ['Mental Math', 'Percentages', 'Fractions']
  },
  {
    id: 'highschool',
    name: 'High School & Exams',
    badge: 'Recommended / Default',
    description: 'SAT/ACT prep, IB Math (AA/AI), AP Calculus AB/BC, High School Math Competitions (AMC/AIME).',
    categories: ['SAT/ACT Prep', 'IB Math', 'AP Calculus', 'High School Competition (AMC/AIME)']
  },
  {
    id: 'university',
    name: 'University & Higher Math',
    badge: 'Advanced',
    description: 'Single & Multivariable Calculus, Linear Algebra, Discrete Math, Putnam/IMC University Competitions.',
    categories: ['University Calculus', 'Linear Algebra', 'Discrete Math', 'University Competition (Putnam/IMC)']
  }
];

const CATEGORY_SUBJECTS = {
  'Mental Math': ['Speed Addition', 'Multiplication Drills', 'Arithmetic Shortcuts'],
  'Percentages': ['Quick % Calculations', 'Ratio & Proportions'],
  'Fractions': ['Fraction Simplification', 'Equivalent Fractions'],
  'SAT/ACT Prep': ['Heart of Algebra', 'Passport to Advanced Math', 'Data Analysis'],
  'IB Math': ['Quadratics & Polynomials', 'Exponentials & Logarithms', 'Trig Functions'],
  'AP Calculus': ['Basic Derivatives', 'Limits & Continuity', 'Fundamental Theorem'],
  'High School Competition (AMC/AIME)': ['Geometry & Triangles', 'Combinatorics & Number Theory', 'Advanced Inequalities'],
  'University Calculus': ['Integration Techniques', 'Partial Derivatives', 'Series & Sequences'],
  'Linear Algebra': ['Matrices & Determinants', 'Vector Dot Products', 'Eigenvalues'],
  'Discrete Math': ['Boolean Logic', 'Set Theory', 'Combinatorics'],
  'University Competition (Putnam/IMC)': ['Abstract Algebra & Matrices', 'Coordinate Geometry & Conics', 'Complex Analysis & Series']
};

const CADENCE_OPTIONS = [
  { hours: 3, label: 'Every 3 Hours', subtext: 'Intensive practice (Maximum refresh rate)' },
  { hours: 6, label: 'Every 6 Hours', subtext: '4 problems per day' },
  { hours: 12, label: 'Every 12 Hours (Default)', subtext: '2 problems per day — Morning & Evening' },
  { hours: 24, label: 'Every 24 Hours', subtext: '1 problem per day — Daily lockscreen challenge' }
];

export default function OnboardingFlow({ onComplete }) {
  const [step, setStep] = useState(1);
  const [selectedLevel, setSelectedLevel] = useState('highschool'); // Default: High School
  const [selectedCategory, setSelectedCategory] = useState('SAT/ACT Prep');
  const [selectedSubjects, setSelectedSubjects] = useState(['Heart of Algebra']);
  const [selectedCadence, setSelectedCadence] = useState(12);

  const activeLevelData = LEVELS.find(l => l.id === selectedLevel);
  const availableCategories = activeLevelData ? activeLevelData.categories : [];
  const availableSubjects = CATEGORY_SUBJECTS[selectedCategory] || [];

  const toggleSubject = (sub) => {
    if (selectedSubjects.includes(sub)) {
      if (selectedSubjects.length > 1) {
        setSelectedSubjects(selectedSubjects.filter(s => s !== sub));
      }
    } else {
      setSelectedSubjects([...selectedSubjects, sub]);
    }
  };

  const handleNextStep = () => {
    if (step === 1) {
      if (!availableCategories.includes(selectedCategory)) {
        setSelectedCategory(availableCategories[0]);
        setSelectedSubjects([CATEGORY_SUBJECTS[availableCategories[0]][0]]);
      }
      setStep(2);
    } else if (step === 2) {
      setSelectedSubjects([availableSubjects[0]]);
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
    <div className="onboarding-container">
      <div className="onboarding-card glass-panel">
        <div className="progress-bar-container">
          <div className="progress-bar" style={{ width: `${(step / 4) * 100}%` }} />
        </div>

        <div className="step-indicator">
          Step {step} of 4 — {step === 1 ? 'Select Education Level' : step === 2 ? 'Choose Curriculum Category' : step === 3 ? 'Target Subjects' : 'Lockscreen Cadence'}
        </div>

        {/* STEP 1: EDUCATION LEVEL */}
        {step === 1 && (
          <div className="onboarding-step">
            <h1 className="step-title">What is your current math level?</h1>
            <p className="step-subtitle">
              We surface bite-sized math problems tailored directly to your learning goals.
            </p>

            <div className="options-grid">
              {LEVELS.map(lvl => (
                <div
                  key={lvl.id}
                  className={`selection-card ${selectedLevel === lvl.id ? 'active' : ''}`}
                  onClick={() => setSelectedLevel(lvl.id)}
                >
                  <div className="card-header-row">
                    <span className="card-title">{lvl.name}</span>
                    {lvl.badge && <span className="card-badge">{lvl.badge}</span>}
                  </div>
                  <p className="card-desc">{lvl.description}</p>
                </div>
              ))}
            </div>
          </div>
        )}

        {/* STEP 2: CURRICULUM CATEGORY */}
        {step === 2 && (
          <div className="onboarding-step">
            <h1 className="step-title">Select your primary target track</h1>
            <p className="step-subtitle">
              Choose the course, exam, or math competition track you want to master.
            </p>

            <div className="options-grid">
              {availableCategories.map(cat => (
                <div
                  key={cat}
                  className={`selection-card ${selectedCategory === cat ? 'active' : ''}`}
                  onClick={() => setSelectedCategory(cat)}
                >
                  <span className="card-title">{cat}</span>
                  <p className="card-desc">Focus area for your lockscreen widget timeline.</p>
                </div>
              ))}
            </div>
          </div>
        )}

        {/* STEP 3: SUBJECT SELECTION */}
        {step === 3 && (
          <div className="onboarding-step">
            <h1 className="step-title">Select specific topics</h1>
            <p className="step-subtitle">
              Pick the topics you want to practice in <strong className="text-highlight">{selectedCategory}</strong>.
            </p>

            <div className="tags-grid">
              {availableSubjects.map(sub => (
                <button
                  key={sub}
                  type="button"
                  className={`tag-chip ${selectedSubjects.includes(sub) ? 'active' : ''}`}
                  onClick={() => toggleSubject(sub)}
                >
                  {selectedSubjects.includes(sub) ? '✓ ' : '+ '}{sub}
                </button>
              ))}
            </div>
          </div>
        )}

        {/* STEP 4: REFRESH CADENCE */}
        {step === 4 && (
          <div className="onboarding-step">
            <h1 className="step-title">How often should problems refresh?</h1>
            <p className="step-subtitle">
              Set your lockscreen widget update frequency. Minimum interval is 3 hours to preserve system battery.
            </p>

            <div className="options-grid">
              {CADENCE_OPTIONS.map(opt => (
                <div
                  key={opt.hours}
                  className={`selection-card ${selectedCadence === opt.hours ? 'active' : ''}`}
                  onClick={() => setSelectedCadence(opt.hours)}
                >
                  <span className="card-title">{opt.label}</span>
                  <p className="card-desc">{opt.subtext}</p>
                </div>
              ))}
            </div>
          </div>
        )}

        {/* ACTION BUTTONS */}
        <div className="onboarding-footer">
          {step > 1 && (
            <button type="button" className="btn-secondary" onClick={() => setStep(step - 1)}>
              Back
            </button>
          )}
          <button type="button" className="btn-primary" onClick={handleNextStep}>
            {step === 4 ? 'Complete Setup & Launch Lockscreen' : 'Continue →'}
          </button>
        </div>
      </div>
    </div>
  );
}
