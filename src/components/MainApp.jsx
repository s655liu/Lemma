import React, { useState, useEffect, useRef } from 'react';
import {
  ArrowLeft,
  ArrowRight,
  Check,
  X,
  Eye,
  EyeOff,
  Smartphone,
  Search,
  CheckCheck,
  RotateCcw,
  Trash2,
  Clock
} from 'lucide-react';
import { fetchProblemQueueWithFallback } from '../lib/problemRepository';
import {
  CATEGORIES_BY_LEVEL,
  SUBJECTS_BY_CATEGORY,
  LEVEL_LABELS,
  getDifficultyLabel
} from '../data/curriculum';
import {
  renderFormattedPrompt,
  evaluateMathEquivalence,
  hasVisualDiagram
} from '../utils/mathEvaluator';
import DiagramRenderer from './DiagramRenderer';
import { SquashSwitch, HoldConfirmButton } from './ui/TactileControls';

export default function MainApp({
  activeTab,
  onTabChange,
  practiceStartIndex = 0,
  appState,
  onStateChange,
  onReturnToLockscreen,
  onResetOnboarding
}) {
  const { streak, solvedCount, mistakeBank, preferences, queue, currentProblemIndex } = appState;

  const [practiceIndex, setPracticeIndex] = useState(practiceStartIndex);
  const [selectedOption, setSelectedOption] = useState(null);
  const [typedAnswer, setTypedAnswer] = useState('');
  const [isRevealed, setIsRevealed] = useState(false);
  const [practiceFeedback, setPracticeFeedback] = useState(null);
  const [mistakeQuery, setMistakeQuery] = useState('');
  const [mistakeCategoryFilter, setMistakeCategoryFilter] = useState('All');

  const feedbackTimerRef = useRef(null);
  const queueRequestIdRef = useRef(0);

  const practiceProblem = queue[practiceIndex] || queue[0];
  const isMultipleChoice =
    practiceProblem?.options &&
    practiceProblem.options.length > 0 &&
    !practiceProblem?.isTextInput;

  const resetPracticeInteraction = () => {
    if (feedbackTimerRef.current) {
      clearTimeout(feedbackTimerRef.current);
      feedbackTimerRef.current = null;
    }
    setSelectedOption(null);
    setTypedAnswer('');
    setIsRevealed(false);
    setPracticeFeedback(null);
  };

  useEffect(() => {
    setPracticeIndex(practiceStartIndex < queue.length ? practiceStartIndex : 0);
  }, [practiceStartIndex, queue.length]);

  useEffect(() => {
    resetPracticeInteraction();
  }, [practiceProblem?.id]);

  useEffect(() => {
    return () => {
      if (feedbackTimerRef.current) clearTimeout(feedbackTimerRef.current);
    };
  }, []);

  const handleNextPracticeProblem = () => {
    resetPracticeInteraction();
    setPracticeIndex((prev) => (queue.length > 0 ? (prev + 1) % queue.length : 0));
  };

  const handlePrevPracticeProblem = () => {
    resetPracticeInteraction();
    setPracticeIndex((prev) => (queue.length > 0 ? (prev - 1 + queue.length) % queue.length : 0));
  };

  const processPracticeResult = (isCorrect, val) => {
    if (feedbackTimerRef.current) clearTimeout(feedbackTimerRef.current);
    const answeredProblem = practiceProblem;
    setPracticeFeedback(isCorrect ? 'correct' : 'incorrect');
    setIsRevealed(true);

    feedbackTimerRef.current = setTimeout(() => {
      feedbackTimerRef.current = null;
      if (isCorrect) {
        onStateChange((prev) => ({
          ...prev,
          streak: prev.streak + 1,
          solvedCount: prev.solvedCount + 1
        }));
      } else {
        onStateChange((prev) => {
          const existing = prev.mistakeBank.find((m) => m.id === answeredProblem.id);
          const updatedMistakes = existing
            ? prev.mistakeBank
            : [
                ...prev.mistakeBank,
                {
                  id: answeredProblem.id,
                  prompt: answeredProblem.prompt,
                  userAnswer: val,
                  correctAnswer: answeredProblem.correctAnswer,
                  explanation: answeredProblem.explanation,
                  category: answeredProblem.category,
                  level: answeredProblem.level
                }
              ];
          return {
            ...prev,
            streak: 0,
            mistakeBank: updatedMistakes
          };
        });
      }
      setPracticeIndex((prev) => (queue.length > 0 ? (prev + 1) % queue.length : 0));
      setSelectedOption(null);
      setTypedAnswer('');
      setIsRevealed(false);
      setPracticeFeedback(null);
    }, isCorrect ? 1500 : 2200);
  };

  const handlePracticeOptionClick = (opt, idx) => {
    if (selectedOption !== null || practiceFeedback !== null || !practiceProblem) return;
    setSelectedOption(idx);
    processPracticeResult(idx === practiceProblem.correctIndex, opt);
  };

  const handlePracticeSubmit = (e) => {
    e.preventDefault();
    if (!typedAnswer.trim() || practiceFeedback !== null || !practiceProblem) return;
    const isCorrect = evaluateMathEquivalence(
      typedAnswer,
      practiceProblem.correctAnswer,
      practiceProblem.acceptableAnswers || []
    );
    processPracticeResult(isCorrect, typedAnswer.trim());
  };

  const handleSelfEvaluation = (isCorrect) => {
    if (practiceFeedback !== null || !practiceProblem) return;
    processPracticeResult(isCorrect, isCorrect ? practiceProblem.correctAnswer : 'Marked for review');
  };

  const shortcutHandlersRef = useRef(null);
  shortcutHandlersRef.current = {
    handleNextPracticeProblem,
    handlePrevPracticeProblem,
    handlePracticeOptionClick,
    isMultipleChoice,
    practiceFeedback,
    practiceProblem
  };

  // Keyboard shortcuts on Practice tab (A-D / 1-4 for MCQ, R to reveal, ArrowLeft/Right to step)
  useEffect(() => {
    if (activeTab !== 'practice') return;
    const onKeyDown = (e) => {
      const tag = e.target?.tagName;
      if (tag === 'INPUT' || tag === 'TEXTAREA' || tag === 'SELECT') return;
      const latest = shortcutHandlersRef.current;

      if (e.key === 'ArrowRight') {
        latest.handleNextPracticeProblem();
      } else if (e.key === 'ArrowLeft') {
        latest.handlePrevPracticeProblem();
      } else if (e.key.toLowerCase() === 'r') {
        setIsRevealed((r) => !r);
      } else if (
        latest.isMultipleChoice &&
        latest.practiceFeedback === null &&
        latest.practiceProblem?.options
      ) {
        const keyMap = { '1': 0, '2': 1, '3': 2, '4': 3, a: 0, b: 1, c: 2, d: 3 };
        const idx = keyMap[e.key.toLowerCase()];
        if (idx !== undefined && latest.practiceProblem.options[idx] !== undefined) {
          latest.handlePracticeOptionClick(latest.practiceProblem.options[idx], idx);
        }
      }
    };
    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, [activeTab]);

  const handleSetPreference = (key, value) => {
    onStateChange((prev) => ({
      ...prev,
      preferences: {
        ...prev.preferences,
        [key]: value
      }
    }));
  };

  const applyTrackQueueUpdate = async (nextLevel, nextCategory, nextSubjects) => {
    resetPracticeInteraction();
    const requestId = ++queueRequestIdRef.current;

    // Immediately reflect preference selection in UI
    onStateChange((prev) => ({
      ...prev,
      preferences: {
        ...prev.preferences,
        level: nextLevel,
        category: nextCategory,
        subjects: nextSubjects
      }
    }));

    const newQueue = await fetchProblemQueueWithFallback({
      level: nextLevel,
      category: nextCategory,
      subjects: nextSubjects,
      count: 10
    });
    if (requestId !== queueRequestIdRef.current) return;

    onStateChange((prev) => ({
      ...prev,
      queue: newQueue,
      currentProblemIndex: 0
    }));
    setPracticeIndex(0);
  };

  const handleLevelChange = (newLevel) => {
    const available = CATEGORIES_BY_LEVEL[newLevel] || ['SAT/ACT Prep'];
    const defaultCategory = available[0];
    const defaultSubjects = SUBJECTS_BY_CATEGORY[defaultCategory] || [];
    applyTrackQueueUpdate(newLevel, defaultCategory, defaultSubjects);
  };

  const handleCategoryChange = (newCategory) => {
    const defaultSubjects = SUBJECTS_BY_CATEGORY[newCategory] || [];
    applyTrackQueueUpdate(preferences.level, newCategory, defaultSubjects);
  };

  const handleToggleSubject = (subject) => {
    const trackSubjects = SUBJECTS_BY_CATEGORY[preferences.category] || [];
    const current = (preferences.subjects || []).filter((s) => trackSubjects.includes(s));
    const base = current.length > 0 ? current : trackSubjects;
    let nextSubjects;
    if (base.includes(subject)) {
      if (base.length <= 1) return;
      nextSubjects = base.filter((s) => s !== subject);
    } else {
      nextSubjects = [...base, subject];
    }
    applyTrackQueueUpdate(preferences.level, preferences.category, nextSubjects);
  };

  const handleMarkMistakeMastered = (mistakeId) => {
    onStateChange((prev) => ({
      ...prev,
      mistakeBank: prev.mistakeBank.filter((m) => m.id !== mistakeId)
    }));
  };

  const handleClearAllMistakes = () => {
    onStateChange((prev) => ({
      ...prev,
      mistakeBank: []
    }));
  };

  const availableCategories = CATEGORIES_BY_LEVEL[preferences.level] || CATEGORIES_BY_LEVEL.highschool;
  const mistakeCategories = ['All', ...Array.from(new Set(mistakeBank.map((m) => m.category || 'General')))];
  const filteredMistakes = mistakeBank.filter((item) => {
    const matchesCat = mistakeCategoryFilter === 'All' || (item.category || 'General') === mistakeCategoryFilter;
    const q = mistakeQuery.trim().toLowerCase();
    const matchesQuery =
      !q ||
      (item.prompt || '').toLowerCase().includes(q) ||
      (item.correctAnswer || '').toLowerCase().includes(q) ||
      (item.category || '').toLowerCase().includes(q);
    return matchesCat && matchesQuery;
  });

  const activeKeyguardProblem = queue[currentProblemIndex] || queue[0];

  return (
    <div className="page-container">
      {/* DASHBOARD VIEW */}
      {activeTab === 'dashboard' && (
        <div className="dashboard-view">
          <div className="page-head">
            <div>
              <h1 className="editorial-heading">Study Ledger</h1>
              <p className="body-lead">
                {preferences.lockscreenEnabled
                  ? `Surfacing ${preferences.category} problems on your keyguard every ${preferences.refreshIntervalHours} hours.`
                  : 'Keyguard widget is currently paused. Re-enable it in Lock Screen Studio or Settings.'}
              </p>
            </div>
            <button type="button" className="btn btn-primary" onClick={() => onTabChange('practice')}>
              <span>Start Practice Drill</span>
              <ArrowRight size={15} strokeWidth={1.9} aria-hidden="true" />
            </button>
          </div>

          {/* TYPOGRAPHIC KPI LEDGER */}
          <section className="kpi-ledger" aria-label="Performance metrics">
            <div className="kpi-cell">
              <span className="kpi-label">Active Streak</span>
              <span className="kpi-value mono-num">{streak}</span>
              <span className="kpi-note">consecutive solves</span>
            </div>
            <div className="kpi-cell">
              <span className="kpi-label">Problems Solved</span>
              <span className="kpi-value mono-num">{solvedCount}</span>
              <span className="kpi-note">keyguard &amp; in-app</span>
            </div>
            <div className="kpi-cell">
              <span className="kpi-label">Review Queue</span>
              <span className="kpi-value mono-num">{mistakeBank.length}</span>
              <span className="kpi-note">logged mistakes</span>
            </div>
            <div className="kpi-cell">
              <span className="kpi-label">Refresh Cadence</span>
              <span className="kpi-value mono-num">{preferences.refreshIntervalHours}h</span>
              <span className="kpi-note">
                {preferences.quietHoursEnabled ? 'quiet 22:00–07:00' : '24h active'}
              </span>
            </div>
          </section>

          {/* ASYMMETRIC TWO-COLUMN WORKSPACE */}
          <div className="dashboard-split">
            <section className="ledger-panel">
              <div className="panel-section-head">
                <span className="panel-section-title">Active Curriculum Track</span>
                <span className={`status-tag ${preferences.lockscreenEnabled ? 'is-live' : ''}`}>
                  <span className="status-dot" aria-hidden="true" />
                  {preferences.lockscreenEnabled ? 'Widget Active' : 'Widget Paused'}
                </span>
              </div>

              <div className="track-summary-meta">
                <span className="meta-pill">{LEVEL_LABELS[preferences.level] || preferences.level}</span>
                <span className="meta-pill meta-pill--accent">{preferences.category}</span>
              </div>

              {activeKeyguardProblem && (
                <div className="next-problem-preview">
                  <div className="preview-label">Currently on Lock Screen · {activeKeyguardProblem.subject}</div>
                  <p
                    className="preview-prompt"
                    dangerouslySetInnerHTML={{
                      __html: renderFormattedPrompt(activeKeyguardProblem.prompt)
                    }}
                  />
                </div>
              )}

              <div className="panel-action-bar">
                <button type="button" className="btn btn-secondary" onClick={onReturnToLockscreen}>
                  <Smartphone size={15} strokeWidth={1.85} aria-hidden="true" />
                  <span>Open Lock Screen Studio</span>
                </button>
                <button type="button" className="btn btn-ghost" onClick={() => onTabChange('settings')}>
                  <span>Configure track</span>
                </button>
              </div>
            </section>

            <section className="ledger-panel">
              <div className="panel-section-head">
                <span className="panel-section-title">Upcoming 48-Hour Queue</span>
                <span className="mono-meta">
                  <Clock size={12} strokeWidth={2} aria-hidden="true" />
                  {queue.length} queued
                </span>
              </div>

              <div className="timeline-list">
                {queue.slice(0, 6).map((item, idx) => {
                  const isCurrent = idx === currentProblemIndex;
                  const offset =
                    ((idx - currentProblemIndex + queue.length) % Math.max(1, queue.length)) *
                    preferences.refreshIntervalHours;
                  return (
                    <button
                      key={item.id}
                      type="button"
                      className={`timeline-item ${isCurrent ? 'is-current' : ''}`}
                      onClick={() => {
                        setPracticeIndex(idx);
                        resetPracticeInteraction();
                        onTabChange('practice');
                      }}
                    >
                      <span className="timeline-offset mono-num">
                        {isCurrent ? 'NOW' : `+${offset}h`}
                      </span>
                      <span
                        className="timeline-prompt math-inline"
                        dangerouslySetInnerHTML={{
                          __html: renderFormattedPrompt(item.shortPrompt || item.prompt)
                        }}
                      />
                    </button>
                  );
                })}
              </div>
            </section>
          </div>
        </div>
      )}

      {/* PRACTICE DRILLS VIEW */}
      {activeTab === 'practice' && (
        <div className="practice-view">
          <div className="practice-toolbar">
            <div className="practice-track-label">
              <span className="meta-pill meta-pill--accent">{practiceProblem?.category || preferences.category}</span>
              <span className="practice-subject">{practiceProblem?.subject}</span>
              {getDifficultyLabel(practiceProblem?.difficulty) && (
                <span className="meta-pill">{getDifficultyLabel(practiceProblem.difficulty)}</span>
              )}
            </div>

            <div className="practice-stepper">
              <button
                type="button"
                className="icon-btn"
                onClick={handlePrevPracticeProblem}
                aria-label="Previous problem"
              >
                <ArrowLeft size={15} strokeWidth={1.9} />
              </button>
              <span className="mono-num practice-counter">
                {String(practiceIndex + 1).padStart(2, '0')} / {String(queue.length).padStart(2, '0')}
              </span>
              <button
                type="button"
                className="icon-btn"
                onClick={handleNextPracticeProblem}
                aria-label="Next problem"
              >
                <ArrowRight size={15} strokeWidth={1.9} />
              </button>
            </div>
          </div>

          <article className="practice-sheet">
            <h1
              className="practice-prompt"
              dangerouslySetInnerHTML={{
                __html: renderFormattedPrompt(practiceProblem?.prompt)
              }}
            />

            {hasVisualDiagram(practiceProblem) && (
              <DiagramRenderer problem={practiceProblem} className="diagram-well" />
            )}

            {isMultipleChoice ? (
              <div className="practice-options-grid">
                {practiceProblem.options.map((opt, idx) => {
                  const isPicked = selectedOption === idx;
                  const isCorrectChoice = idx === practiceProblem.correctIndex;
                  let stateClass = '';
                  if (practiceFeedback !== null) {
                    if (isPicked && practiceFeedback === 'correct') stateClass = 'is-correct';
                    else if (isPicked && practiceFeedback === 'incorrect') stateClass = 'is-incorrect';
                    else if (practiceFeedback === 'incorrect' && isCorrectChoice) stateClass = 'is-correct-hint';
                  }

                  return (
                    <button
                      key={`${practiceProblem.id}-${idx}`}
                      type="button"
                      disabled={practiceFeedback !== null}
                      className={`practice-option ${stateClass}`}
                      onClick={() => handlePracticeOptionClick(opt, idx)}
                    >
                      <span className="option-keycap mono-num">
                        {String.fromCharCode(65 + idx)}
                      </span>
                      <span
                        className="option-label math-inline"
                        dangerouslySetInnerHTML={{ __html: renderFormattedPrompt(opt) }}
                      />
                    </button>
                  );
                })}
              </div>
            ) : (
              <div className="practice-open-ended">
                <form className="math-input-group" onSubmit={handlePracticeSubmit}>
                  <input
                    type="text"
                    className="math-input"
                    placeholder="Enter answer (fractions, decimals, or expressions like 1/3, ln(2))"
                    value={typedAnswer}
                    disabled={practiceFeedback !== null}
                    onChange={(e) => setTypedAnswer(e.target.value)}
                    aria-label="Type your math answer"
                  />
                  <button
                    type="submit"
                    className="btn btn-primary"
                    disabled={!typedAnswer.trim() || practiceFeedback !== null}
                  >
                    Check Answer
                  </button>
                </form>

                {isRevealed && practiceFeedback === null && (
                  <div className="self-grade-row">
                    <span className="self-grade-hint">Solved mentally? Grade your result:</span>
                    <div className="self-grade-actions">
                      <button
                        type="button"
                        className="btn btn-correct"
                        onClick={() => handleSelfEvaluation(true)}
                      >
                        <Check size={15} strokeWidth={2.2} aria-hidden="true" />
                        <span>Got it right</span>
                      </button>
                      <button
                        type="button"
                        className="btn btn-secondary"
                        onClick={() => handleSelfEvaluation(false)}
                      >
                        <X size={15} strokeWidth={2.2} aria-hidden="true" />
                        <span>Add to Mistake Bank</span>
                      </button>
                    </div>
                  </div>
                )}
              </div>
            )}

            <div className="practice-sheet-footer">
              <button
                type="button"
                className="btn btn-ghost"
                onClick={() => setIsRevealed((r) => !r)}
              >
                {isRevealed ? (
                  <>
                    <EyeOff size={15} strokeWidth={1.85} aria-hidden="true" />
                    <span>Hide solution</span>
                  </>
                ) : (
                  <>
                    <Eye size={15} strokeWidth={1.85} aria-hidden="true" />
                    <span>Reveal solution</span>
                  </>
                )}
              </button>

              <span className="shortcut-hint mono-meta">
                {isMultipleChoice ? 'Keys A–D answer · R reveal · ←/→ step' : 'Enter check · R reveal · ←/→ step'}
              </span>
            </div>

            {isRevealed && (
              <div className="solution-panel">
                <div className="solution-answer-row">
                  <span className="solution-tag">Answer</span>
                  <strong
                    className="mono-num math-inline"
                    dangerouslySetInnerHTML={{
                      __html: renderFormattedPrompt(practiceProblem?.correctAnswer)
                    }}
                  />
                </div>
                <p
                  className="solution-derivation"
                  dangerouslySetInnerHTML={{
                    __html: renderFormattedPrompt(practiceProblem?.explanation)
                  }}
                />
              </div>
            )}

            {practiceFeedback && (
              <div className={`inline-feedback inline-feedback--${practiceFeedback}`} role="status">
                {practiceFeedback === 'correct' ? (
                  <>
                    <Check size={15} strokeWidth={2.2} aria-hidden="true" />
                    <span>Correct. Streak incremented — loading next problem.</span>
                  </>
                ) : (
                  <>
                    <X size={15} strokeWidth={2.2} aria-hidden="true" />
                    <span>Logged to Mistake Bank for review — loading next problem.</span>
                  </>
                )}
              </div>
            )}
          </article>
        </div>
      )}

      {/* MISTAKE BANK VIEW */}
      {activeTab === 'mistakes' && (
        <div className="mistakes-view">
          <div className="page-head">
            <div>
              <h1 className="editorial-heading">Mistake Bank</h1>
              <p className="body-lead">
                Every missed problem from your lock screen or practice drills stays here until you mark it mastered.
              </p>
            </div>
            {mistakeBank.length > 0 && (
              <HoldConfirmButton
                label="Hold to clear all"
                holdingLabel="Clearing bank…"
                onConfirm={handleClearAllMistakes}
                icon={<Trash2 size={14} strokeWidth={1.9} aria-hidden="true" />}
              />
            )}
          </div>

          {mistakeBank.length > 0 && (
            <div className="filter-bar">
              <div className="search-field">
                <Search size={15} strokeWidth={1.85} className="search-icon" aria-hidden="true" />
                <input
                  type="search"
                  placeholder="Search problems or answers…"
                  value={mistakeQuery}
                  onChange={(e) => setMistakeQuery(e.target.value)}
                  aria-label="Search mistake bank"
                />
              </div>

              <div className="filter-chips" role="group" aria-label="Filter by track">
                {mistakeCategories.map((cat) => (
                  <button
                    key={cat}
                    type="button"
                    className={`filter-chip ${mistakeCategoryFilter === cat ? 'is-active' : ''}`}
                    onClick={() => setMistakeCategoryFilter(cat)}
                  >
                    {cat}
                  </button>
                ))}
              </div>
            </div>
          )}

          {mistakeBank.length === 0 ? (
            <div className="empty-ledger">
              <CheckCheck size={24} strokeWidth={1.7} aria-hidden="true" />
              <h2>Review queue is clear</h2>
              <p>
                No missed problems are logged right now. Solve a few drills or test your lock screen widget to build your review log.
              </p>
              <button type="button" className="btn btn-primary" onClick={() => onTabChange('practice')}>
                <span>Open Practice Drills</span>
                <ArrowRight size={15} strokeWidth={1.9} aria-hidden="true" />
              </button>
            </div>
          ) : filteredMistakes.length === 0 ? (
            <div className="empty-ledger">
              <h2>No matching mistakes</h2>
              <p>Try clearing your search query or switching the track filter.</p>
            </div>
          ) : (
            <div className="mistake-stack">
              {filteredMistakes.map((item, idx) => (
                <article key={item.id || idx} className="mistake-entry">
                  <div className="mistake-entry-head">
                    <span className="meta-pill">{item.category || 'General'}</span>
                    <button
                      type="button"
                      className="btn btn-ghost btn-sm"
                      onClick={() => handleMarkMistakeMastered(item.id)}
                    >
                      <Check size={14} strokeWidth={2} aria-hidden="true" />
                      <span>Mark mastered</span>
                    </button>
                  </div>

                  <h2
                    className="mistake-entry-prompt"
                    dangerouslySetInnerHTML={{ __html: renderFormattedPrompt(item.prompt) }}
                  />

                  <div className="answer-diff">
                    <div className="diff-item diff-item--wrong">
                      <span className="diff-label">Submitted</span>
                      <span
                        className="mono-num math-inline"
                        dangerouslySetInnerHTML={{ __html: renderFormattedPrompt(item.userAnswer) }}
                      />
                    </div>
                    <div className="diff-item diff-item--right">
                      <span className="diff-label">Correct</span>
                      <span
                        className="mono-num math-inline"
                        dangerouslySetInnerHTML={{ __html: renderFormattedPrompt(item.correctAnswer) }}
                      />
                    </div>
                  </div>

                  <p
                    className="mistake-derivation"
                    dangerouslySetInnerHTML={{ __html: renderFormattedPrompt(item.explanation) }}
                  />
                </article>
              ))}
            </div>
          )}
        </div>
      )}

      {/* SETTINGS VIEW */}
      {activeTab === 'settings' && (
        <div className="settings-view">
          <div className="page-head">
            <div>
              <h1 className="editorial-heading">Settings</h1>
              <p className="body-lead">
                Control lock screen visibility, quiet hours, curriculum track, and timeline refresh intervals.
              </p>
            </div>
          </div>

          <section className="ledger-panel settings-group">
            <h2 className="settings-group-title">Keyguard &amp; Notifications</h2>

            <div className="panel-row">
              <div>
                <div className="panel-row-title">Show problems on lock screen</div>
                <div className="panel-row-desc">
                  Display interactive math widgets on your phone keyguard.
                </div>
              </div>
              <SquashSwitch
                checked={preferences.lockscreenEnabled}
                onChange={(val) => handleSetPreference('lockscreenEnabled', val)}
                label="Show problems on lock screen"
              />
            </div>

            <div className="panel-row">
              <div>
                <div className="panel-row-title">Daily problem reminders</div>
                <div className="panel-row-desc">
                  Send push alerts when a new problem enters your widget timeline.
                </div>
              </div>
              <SquashSwitch
                checked={preferences.notificationsEnabled}
                onChange={(val) => handleSetPreference('notificationsEnabled', val)}
                label="Daily problem reminders"
              />
            </div>

            <div className="panel-row">
              <div>
                <div className="panel-row-title">Quiet Hours (22:00 – 07:00)</div>
                <div className="panel-row-desc">
                  Pause lock screen widget refreshes overnight to respect focus and sleep.
                </div>
              </div>
              <SquashSwitch
                checked={preferences.quietHoursEnabled}
                onChange={(val) => handleSetPreference('quietHoursEnabled', val)}
                label="Quiet hours"
              />
            </div>
          </section>

          <section className="ledger-panel settings-group">
            <h2 className="settings-group-title">Curriculum &amp; Cadence</h2>

            <div className="panel-row panel-row--wrap">
              <div>
                <label htmlFor="level-select" className="panel-row-title">
                  Education level
                </label>
                <div className="panel-row-desc">Choose your overall curriculum tier.</div>
              </div>
              <select
                id="level-select"
                className="select-input"
                value={preferences.level}
                onChange={(e) => handleLevelChange(e.target.value)}
              >
                <option value="foundations">Foundations &amp; Drills</option>
                <option value="highschool">High School &amp; Exams</option>
                <option value="university">University &amp; Higher Math</option>
              </select>
            </div>

            <div className="panel-row panel-row--wrap">
              <div>
                <label htmlFor="category-select" className="panel-row-title">
                  Curriculum track
                </label>
                <div className="panel-row-desc">Exam or course queued to your lock screen.</div>
              </div>
              <select
                id="category-select"
                className="select-input"
                value={preferences.category}
                onChange={(e) => handleCategoryChange(e.target.value)}
              >
                {availableCategories.map((cat) => (
                  <option key={cat} value={cat}>
                    {cat}
                  </option>
                ))}
              </select>
            </div>

            <div className="panel-row panel-row--wrap">
              <div>
                <div className="panel-row-title">Focus topics</div>
                <div className="panel-row-desc">
                  Filter your lock screen queue to specific topics in {preferences.category}.
                </div>
              </div>
              <div className="filter-chips" role="group" aria-label="Focus topics">
                {(SUBJECTS_BY_CATEGORY[preferences.category] || []).map((sub) => {
                  const trackSubjects = SUBJECTS_BY_CATEGORY[preferences.category] || [];
                  const validSelected = (preferences.subjects || []).filter((s) =>
                    trackSubjects.includes(s)
                  );
                  const active =
                    validSelected.length === 0 ? true : validSelected.includes(sub);
                  return (
                    <button
                      key={sub}
                      type="button"
                      aria-pressed={active}
                      className={`filter-chip ${active ? 'is-active' : ''}`}
                      onClick={() => handleToggleSubject(sub)}
                    >
                      {sub}
                    </button>
                  );
                })}
              </div>
            </div>

            <div className="panel-row panel-row--wrap">
              <div>
                <div className="panel-row-title">Lock screen refresh cadence</div>
                <div className="panel-row-desc">
                  Minimum 3 hours to stay within iOS WidgetKit battery budget.
                </div>
              </div>
              <div className="cadence-segmented" role="group" aria-label="Refresh cadence">
                {[3, 6, 12, 24].map((h) => (
                  <button
                    key={h}
                    type="button"
                    aria-pressed={preferences.refreshIntervalHours === h}
                    className={`cadence-option mono-num ${preferences.refreshIntervalHours === h ? 'is-active' : ''}`}
                    onClick={() => handleSetPreference('refreshIntervalHours', h)}
                  >
                    {h}h
                  </button>
                ))}
              </div>
            </div>
          </section>

          <section className="ledger-panel settings-group">
            <h2 className="settings-group-title">Setup</h2>
            <div className="panel-row panel-row--wrap">
              <div>
                <div className="panel-row-title">Restart 4-step onboarding</div>
                <div className="panel-row-desc">
                  Walk through level, track, topic, and cadence selection again.
                </div>
              </div>
              <HoldConfirmButton
                label="Hold to restart setup"
                holdingLabel="Restarting…"
                onConfirm={onResetOnboarding}
                icon={<RotateCcw size={14} strokeWidth={1.9} aria-hidden="true" />}
              />
            </div>
          </section>
        </div>
      )}
    </div>
  );
}
