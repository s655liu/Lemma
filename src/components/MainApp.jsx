import React, { useState } from 'react';
import { generateProblemQueue } from '../engine/proceduralEngine';
import { renderFormattedPrompt } from '../utils/mathEvaluator';

const CATEGORIES_BY_LEVEL = {
  foundations: ['Mental Math', 'Percentages', 'Fractions'],
  highschool: ['SAT/ACT Prep', 'IB Math (AA/AI)', 'AP Calculus', 'High School Competition (AMC/AIME)'],
  university: ['University Calculus', 'Linear Algebra', 'Discrete Math', 'University Competition (Putnam/IMC)']
};

export default function MainApp({ appState, onStateChange, onReturnToLockscreen, onResetOnboarding }) {
  const { streak, solvedCount, mistakeBank, preferences, queue, currentProblemIndex } = appState;
  const [activeTab, setActiveTab] = useState('dashboard');

  const [practiceIndex, setPracticeIndex] = useState(0);
  const [selectedOption, setSelectedOption] = useState(null);
  const [isRevealed, setIsRevealed] = useState(false);
  const [practiceFeedback, setPracticeFeedback] = useState(null);

  const practiceProblem = queue[practiceIndex] || queue[0];
  const isMultipleChoice = practiceProblem?.options && practiceProblem?.options.length > 0 && !practiceProblem?.isTextInput;

  const handleNextPracticeProblem = () => {
    const nextIdx = (practiceIndex + 1) % queue.length;
    setPracticeIndex(nextIdx);
    setSelectedOption(null);
    setIsRevealed(false);
    setPracticeFeedback(null);
  };

  const handlePrevPracticeProblem = () => {
    const prevIdx = (practiceIndex - 1 + queue.length) % queue.length;
    setPracticeIndex(prevIdx);
    setSelectedOption(null);
    setIsRevealed(false);
    setPracticeFeedback(null);
  };

  const handleTogglePreference = (key) => {
    const updated = {
      ...appState,
      preferences: {
        ...preferences,
        [key]: !preferences[key]
      }
    };
    onStateChange(updated);
  };

  const handleUpdateCadence = (newCadence) => {
    const updated = {
      ...appState,
      preferences: {
        ...preferences,
        refreshIntervalHours: newCadence
      }
    };
    onStateChange(updated);
  };

  const handleLevelChange = (newLevel) => {
    const available = CATEGORIES_BY_LEVEL[newLevel] || ['SAT/ACT Prep'];
    const defaultCategory = available[0];
    const newQueue = generateProblemQueue(newLevel, defaultCategory, 10);
    const updated = {
      ...appState,
      preferences: {
        ...preferences,
        level: newLevel,
        category: defaultCategory
      },
      queue: newQueue,
      currentProblemIndex: 0
    };
    onStateChange(updated);
    setPracticeIndex(0);
  };

  const handleCategoryChange = (newCategory) => {
    const newQueue = generateProblemQueue(preferences.level, newCategory, 10);
    const updated = {
      ...appState,
      preferences: {
        ...preferences,
        category: newCategory
      },
      queue: newQueue,
      currentProblemIndex: 0
    };
    onStateChange(updated);
    setPracticeIndex(0);
  };

  const handlePracticeOptionClick = (opt, idx) => {
    if (selectedOption !== null) return;
    setSelectedOption(idx);
    const isCorrect = idx === practiceProblem.correctIndex;
    processPracticeResult(isCorrect, opt);
  };

  const handleSelfEvaluation = (isCorrect) => {
    processPracticeResult(isCorrect, 'Self Evaluated');
  };

  const processPracticeResult = (isCorrect, val) => {
    if (isCorrect) {
      setPracticeFeedback('correct');
      setTimeout(() => {
        const nextIdx = (practiceIndex + 1) % queue.length;
        onStateChange({
          ...appState,
          streak: streak + 1,
          solvedCount: solvedCount + 1
        });
        setPracticeIndex(nextIdx);
        setSelectedOption(null);
        setIsRevealed(false);
        setPracticeFeedback(null);
      }, 1400);
    } else {
      setPracticeFeedback('incorrect');
      const existing = mistakeBank.find(m => m.id === practiceProblem.id);
      const updatedMistakes = existing ? mistakeBank : [
        ...mistakeBank,
        {
          id: practiceProblem.id,
          prompt: practiceProblem.prompt,
          userAnswer: val,
          correctAnswer: practiceProblem.correctAnswer,
          explanation: practiceProblem.explanation,
          category: practiceProblem.category,
          level: practiceProblem.level
        }
      ];

      setTimeout(() => {
        const nextIdx = (practiceIndex + 1) % queue.length;
        onStateChange({
          ...appState,
          streak: 0,
          mistakeBank: updatedMistakes
        });
        setPracticeIndex(nextIdx);
        setSelectedOption(null);
        setIsRevealed(false);
        setPracticeFeedback(null);
      }, 1800);
    }
  };

  const availableCategories = CATEGORIES_BY_LEVEL[preferences.level] || CATEGORIES_BY_LEVEL.highschool;

  return (
    <div className="main-app-container">
      {/* HEADER NAVBAR */}
      <header className="app-header glass-panel">
        <div className="brand-title">
          <span className="brand-logo">∑</span>
          <span>Math Lock</span>
        </div>
        <div className="nav-actions">
          <button type="button" className="btn-lockscreen-preview" onClick={onReturnToLockscreen}>
            📱 Test Lock Screen
          </button>
        </div>
      </header>

      {/* NAVIGATION TABS */}
      <nav className="tab-navigation">
        <button
          type="button"
          className={`tab-btn ${activeTab === 'dashboard' ? 'active' : ''}`}
          onClick={() => setActiveTab('dashboard')}
        >
          📊 Dashboard
        </button>
        <button
          type="button"
          className={`tab-btn ${activeTab === 'practice' ? 'active' : ''}`}
          onClick={() => setActiveTab('practice')}
        >
          ⚡ Practice Drills
        </button>
        <button
          type="button"
          className={`tab-btn ${activeTab === 'mistakes' ? 'active' : ''}`}
          onClick={() => setActiveTab('mistakes')}
        >
          📕 Mistake Bank ({mistakeBank.length})
        </button>
        <button
          type="button"
          className={`tab-btn ${activeTab === 'settings' ? 'active' : ''}`}
          onClick={() => setActiveTab('settings')}
        >
          ⚙️ Settings
        </button>
      </nav>

      {/* MAIN CONTENT AREA */}
      <main className="tab-content">
        {/* DASHBOARD TAB */}
        {activeTab === 'dashboard' && (
          <div className="dashboard-grid">
            {/* STAT CARDS */}
            <div className="stat-card glass-panel">
              <div className="stat-icon">🔥</div>
              <div className="stat-val">{streak}</div>
              <div className="stat-lbl">Day Lockscreen Streak</div>
            </div>

            <div className="stat-card glass-panel">
              <div className="stat-icon">🎯</div>
              <div className="stat-val">{solvedCount}</div>
              <div className="stat-lbl">Problems Solved</div>
            </div>

            <div className="stat-card glass-panel">
              <div className="stat-icon">⏳</div>
              <div className="stat-val">{preferences.refreshIntervalHours}h</div>
              <div className="stat-lbl">Lockscreen Refresh Rate</div>
            </div>

            {/* ACTIVE TRACK SUMMARY & IN-APP PRACTICE LAUNCHER */}
            <div className="info-card glass-panel full-width">
              <h2>Current Active Track</h2>
              <div className="track-badges">
                <span className="badge-pill highlight">{preferences.level.toUpperCase()}</span>
                <span className="badge-pill highlight">{preferences.category}</span>
                <span className={`badge-pill ${preferences.lockscreenEnabled ? 'enabled' : 'disabled'}`}>
                  {preferences.lockscreenEnabled ? '● Widget Active' : '○ Widget Paused'}
                </span>
              </div>
              <p className="track-desc">
                {preferences.lockscreenEnabled
                  ? `Surfacing a new ${preferences.category} problem to your keyguard widget every ${preferences.refreshIntervalHours} hours.`
                  : 'Lock screen display is currently turned OFF. Turn it back on in Settings.'}
              </p>
              <div className="card-actions" style={{ display: 'flex', gap: '0.75rem', marginTop: '1rem' }}>
                <button type="button" className="btn-primary" onClick={() => setActiveTab('practice')}>
                  ⚡ Start In-App Practice Session →
                </button>
                <button type="button" className="btn-secondary" onClick={onReturnToLockscreen}>
                  📱 Test Lock Screen Widget
                </button>
              </div>
            </div>
          </div>
        )}

        {/* IN-APP PRACTICE DRILLS TAB */}
        {activeTab === 'practice' && (
          <div className="practice-container glass-panel">
            <div className="widget-header">
              <div className="widget-badge">
                <span className="badge-icon">⚡</span>
                <span className="badge-text">{practiceProblem?.category || preferences.category}</span>
              </div>
              <div className="practice-nav-controls" style={{ display: 'flex', gap: '0.5rem', alignItems: 'center' }}>
                <button
                  type="button"
                  className="btn-secondary"
                  style={{ padding: '0.35rem 0.75rem', fontSize: '0.8rem' }}
                  onClick={handlePrevPracticeProblem}
                >
                  ← Prev
                </button>
                <span style={{ fontSize: '0.8rem', color: '#a1a1aa' }}>
                  {practiceIndex + 1} / {queue.length}
                </span>
                <button
                  type="button"
                  className="btn-next-question-pill"
                  onClick={handleNextPracticeProblem}
                >
                  Next →
                </button>
              </div>
            </div>

            <div className="widget-problem-section" style={{ marginTop: '1rem' }}>
              <div className="widget-subject-tag">{practiceProblem?.subject}</div>
              
              {/* FORMATTED PROMPT */}
              <h2
                className="widget-prompt"
                style={{ fontSize: '1.25rem' }}
                dangerouslySetInnerHTML={{ __html: renderFormattedPrompt(practiceProblem?.prompt) }}
              />

              {/* DIAGRAM RENDERER */}
              {practiceProblem?.diagramSvg && (
                <div
                  className="widget-diagram-container"
                  dangerouslySetInnerHTML={{ __html: sanitizeSvg(practiceProblem.diagramSvg) }}
                />
              )}
            </div>

            {/* MULTIPLE CHOICE VS MENTAL SOLVE */}
            {isMultipleChoice ? (
              <div className="widget-options-grid">
                {practiceProblem?.options.map((opt, idx) => {
                  let btnClass = 'widget-option-btn';
                  if (selectedOption === idx) {
                    btnClass += practiceFeedback === 'correct' ? ' correct-btn' : ' incorrect-btn';
                  }

                  return (
                    <button
                      key={opt}
                      type="button"
                      className={btnClass}
                      onClick={() => handlePracticeOptionClick(opt, idx)}
                    >
                      <span className="opt-letter">{String.fromCharCode(65 + idx)}</span>
                      <span className="opt-text">{opt}</span>
                    </button>
                  );
                })}
              </div>
            ) : (
              <div className="open-ended-actions" style={{ marginBottom: '1rem' }}>
                {!isRevealed ? (
                  <button
                    type="button"
                    className="btn-primary full-btn"
                    onClick={() => setIsRevealed(true)}
                  >
                    💡 Reveal Answer & Solution
                  </button>
                ) : (
                  <div className="self-eval-buttons" style={{ display: 'flex', gap: '0.75rem' }}>
                    <button
                      type="button"
                      className="btn-primary"
                      style={{ flex: 1 }}
                      onClick={() => handleSelfEvaluation(true)}
                    >
                      ✓ I Got It Right (+1)
                    </button>
                    <button
                      type="button"
                      className="btn-secondary"
                      style={{ flex: 1 }}
                      onClick={() => handleSelfEvaluation(false)}
                    >
                      ✗ Need Review
                    </button>
                  </div>
                )}
              </div>
            )}

            {/* REVEALED EXPLANATION BOX */}
            {isRevealed && (
              <div className="widget-explanation-box">
                <div className="exp-correct-ans">
                  Answer: <strong>{practiceProblem?.correctAnswer}</strong>
                </div>
                <div
                  className="exp-step"
                  dangerouslySetInnerHTML={{ __html: renderFormattedPrompt(practiceProblem?.explanation) }}
                />
              </div>
            )}

            {/* FEEDBACK BANNER */}
            {practiceFeedback && (
              <div className={`feedback-banner ${practiceFeedback}`}>
                {practiceFeedback === 'correct' ? '🎉 Correct! +1 Streak' : '❌ Logged to Mistake Bank'}
              </div>
            )}
          </div>
        )}

        {/* MISTAKE BANK TAB */}
        {activeTab === 'mistakes' && (
          <div className="mistakes-section">
            <h2>Review Queue (Mistake Bank)</h2>
            <p className="subtitle">Lockscreen and practice problems answered incorrectly are saved here for review.</p>

            {mistakeBank.length === 0 ? (
              <div className="empty-state glass-panel">
                <p>🎉 No mistakes logged! You're getting all problems correct.</p>
              </div>
            ) : (
              <div className="mistake-list">
                {mistakeBank.map((item, idx) => (
                  <div key={item.id || idx} className="mistake-card glass-panel">
                    <div className="mistake-header">
                      <span className="mistake-cat">{item.category || 'General'}</span>
                    </div>
                    <h3
                      className="mistake-prompt"
                      dangerouslySetInnerHTML={{ __html: renderFormattedPrompt(item.prompt) }}
                    />
                    <div className="ans-comparison">
                      <div className="ans-wrong">Your Answer: <span>{item.userAnswer}</span></div>
                      <div className="ans-right">Correct Answer: <span>{item.correctAnswer}</span></div>
                    </div>
                    <div
                      className="exp-box"
                      dangerouslySetInnerHTML={{ __html: renderFormattedPrompt(item.explanation) }}
                    />
                  </div>
                ))}
              </div>
            )}
          </div>
        )}

        {/* SETTINGS TAB */}
        {activeTab === 'settings' && (
          <div className="settings-section glass-panel">
            <h2>App & Lockscreen Display Settings</h2>

            {/* TOGGLE 1: DISPLAY ON LOCKSCREEN */}
            <div className="setting-row">
              <div>
                <h3>Show Problems on Lock Screen</h3>
                <p>Enable or disable widget content on your phone keyguard</p>
              </div>
              <label className="switch-toggle">
                <input
                  type="checkbox"
                  checked={preferences.lockscreenEnabled}
                  onChange={() => handleTogglePreference('lockscreenEnabled')}
                />
                <span className="slider"></span>
              </label>
            </div>

            {/* TOGGLE 2: PUSH NOTIFICATIONS */}
            <div className="setting-row">
              <div>
                <h3>Daily Reminders & Notifications</h3>
                <p>Get push notification alerts when new problems arrive</p>
              </div>
              <label className="switch-toggle">
                <input
                  type="checkbox"
                  checked={preferences.notificationsEnabled}
                  onChange={() => handleTogglePreference('notificationsEnabled')}
                />
                <span className="slider"></span>
              </label>
            </div>

            {/* TOGGLE 3: QUIET HOURS */}
            <div className="setting-row">
              <div>
                <h3>Quiet Hours (Do Not Disturb)</h3>
                <p>Pause lockscreen widget updates between 10 PM and 7 AM</p>
              </div>
              <label className="switch-toggle">
                <input
                  type="checkbox"
                  checked={preferences.quietHoursEnabled}
                  onChange={() => handleTogglePreference('quietHoursEnabled')}
                />
                <span className="slider"></span>
              </label>
            </div>

            {/* TARGET LEVEL */}
            <div className="setting-row">
              <div>
                <h3>Target Education Level</h3>
                <p>Select your general education level</p>
              </div>
              <select
                className="custom-select"
                value={preferences.level}
                onChange={(e) => handleLevelChange(e.target.value)}
              >
                <option value="foundations">Foundations & Drills</option>
                <option value="highschool">High School & Exams</option>
                <option value="university">University & Higher Math</option>
              </select>
            </div>

            {/* SPECIFIC CATEGORY / EXAM TRACK */}
            <div className="setting-row">
              <div>
                <h3>Specific Category / Exam Track</h3>
                <p>Pick the exact exam or course you want to surface</p>
              </div>
              <select
                className="custom-select"
                value={preferences.category}
                onChange={(e) => handleCategoryChange(e.target.value)}
              >
                {availableCategories.map(cat => (
                  <option key={cat} value={cat}>{cat}</option>
                ))}
              </select>
            </div>

            {/* REFRESH CADENCE */}
            <div className="setting-row">
              <div>
                <h3>Lockscreen Refresh Cadence</h3>
                <p>Minimum is 3-6 hours to preserve phone battery</p>
              </div>
              <div className="cadence-btn-group">
                {[3, 6, 12, 24].map((h) => (
                  <button
                    key={h}
                    type="button"
                    className={`cadence-btn ${preferences.refreshIntervalHours === h ? 'active' : ''}`}
                    onClick={() => handleUpdateCadence(h)}
                  >
                    {h}h {h === 12 ? '(Default)' : ''}
                  </button>
                ))}
              </div>
            </div>

            {/* RESTART ONBOARDING */}
            <div className="setting-row">
              <div>
                <h3>Re-run Onboarding</h3>
                <p>Restart full 4-step preference setup flow</p>
              </div>
              <button type="button" className="btn-secondary" onClick={onResetOnboarding}>
                Restart Setup Flow
              </button>
            </div>
          </div>
        )}
      </main>
    </div>
  );
}
