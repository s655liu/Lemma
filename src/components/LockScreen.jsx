import React, { useState, useEffect, useRef } from 'react';
import {
  ArrowRight,
  Bell,
  Check,
  X,
  Eye,
  EyeOff,
  LayoutGrid,
  Moon,
  PauseCircle,
  Play,
  RefreshCw,
  SkipForward,
  Smartphone,
  Wifi,
  BatteryFull,
  ChevronRight,
  Clock
} from 'lucide-react';
import { fetchProblemQueueWithFallback } from '../lib/problemRepository';
import { getDifficultyLabel } from '../data/curriculum';
import {
  renderFormattedPrompt,
  evaluateMathEquivalence,
  hasVisualDiagram
} from '../utils/mathEvaluator';
import DiagramRenderer from './DiagramRenderer';
import { SquashSwitch } from './ui/TactileControls';

const SURFACES = [
  { id: 'lockscreen', label: 'Lock Screen', icon: Smartphone },
  { id: 'notification', label: 'Rich Alert', icon: Bell },
  { id: 'home', label: 'Home Widget', icon: LayoutGrid }
];

export default function LockScreen({ appState, onStateChange, onUnlock, onOpenPractice }) {
  const { queue, currentProblemIndex, preferences } = appState;

  const [surface, setSurface] = useState('lockscreen'); // 'lockscreen' | 'notification' | 'home'
  const [isRevealed, setIsRevealed] = useState(false);
  const [selectedOption, setSelectedOption] = useState(null);
  const [typedAnswer, setTypedAnswer] = useState('');
  const [feedback, setFeedback] = useState(null); // 'correct' | 'incorrect'
  const [simulateQuietHours, setSimulateQuietHours] = useState(false);
  const [isRefreshingQueue, setIsRefreshingQueue] = useState(false);
  const [currentTime, setCurrentTime] = useState(new Date());
  const feedbackTimerRef = useRef(null);

  useEffect(() => {
    const timer = setInterval(() => setCurrentTime(new Date()), 1000);
    return () => clearInterval(timer);
  }, []);

  useEffect(() => {
    return () => {
      if (feedbackTimerRef.current) clearTimeout(feedbackTimerRef.current);
    };
  }, []);

  // Smart surface routing matching iOS WidgetKit + Rich Notifications:
  // - Compact Lock Screen widget skips diagram-heavy problems so you never squint or click to expand.
  // - Rich Alert & Home Widget display all problems including full parametric diagrams.
  const resolveDisplayedSlot = () => {
    if (!queue.length) return { problem: null, index: 0, skippedDiagram: false };
    const safeIdx = ((currentProblemIndex % queue.length) + queue.length) % queue.length;
    const rawProblem = queue[safeIdx];

    if (surface === 'lockscreen' && hasVisualDiagram(rawProblem)) {
      for (let offset = 1; offset < queue.length; offset += 1) {
        const idx = (safeIdx + offset) % queue.length;
        if (!hasVisualDiagram(queue[idx])) {
          return { problem: queue[idx], index: idx, skippedDiagram: true };
        }
      }
    }

    return { problem: rawProblem, index: safeIdx, skippedDiagram: false };
  };

  const { problem: currentProblem, index: displayedIndex, skippedDiagram } = resolveDisplayedSlot();
  const hasDiagramInQueue = queue.some((p) => hasVisualDiagram(p));

  const clearPendingFeedback = () => {
    if (feedbackTimerRef.current) {
      clearTimeout(feedbackTimerRef.current);
      feedbackTimerRef.current = null;
    }
  };

  const resetLocalInteraction = () => {
    clearPendingFeedback();
    setIsRevealed(false);
    setSelectedOption(null);
    setTypedAnswer('');
    setFeedback(null);
  };

  const handleSurfaceChange = (nextSurface) => {
    resetLocalInteraction();
    setSurface(nextSurface);

    // If user switches to Rich Alert or Home Widget and a diagram problem exists in the queue,
    // jump to a diagram problem if the current one has no diagram so they can preview it right away.
    if (nextSurface !== 'lockscreen' && currentProblem && !hasVisualDiagram(currentProblem)) {
      const diagramIdx = queue.findIndex((p) => hasVisualDiagram(p));
      if (diagramIdx !== -1) {
        onStateChange((prev) => ({ ...prev, currentProblemIndex: diagramIdx }));
      }
    }
  };

  const formatClock = (date) => {
    if (simulateQuietHours) return '22:30';
    return date.toLocaleTimeString([], { hour: '2-digit', minute: '2-digit', hour12: false });
  };

  const formatDate = (date) => {
    return date.toLocaleDateString([], { weekday: 'long', month: 'long', day: 'numeric' });
  };

  const setLockscreenEnabled = (nextVal) => {
    clearPendingFeedback();
    onStateChange((prev) => ({
      ...prev,
      preferences: {
        ...prev.preferences,
        lockscreenEnabled: nextVal
      }
    }));
  };

  const handleSelectQueueProblem = (idx) => {
    resetLocalInteraction();
    const target = queue[idx];
    // If the user explicitly clicks a diagram problem in the timeline while on compact Lock Screen,
    // automatically switch to Rich Alert so they see how it actually surfaces on iPhone!
    if (surface === 'lockscreen' && hasVisualDiagram(target)) {
      setSurface('notification');
    }
    onStateChange((prev) => ({
      ...prev,
      currentProblemIndex: idx
    }));
  };

  const getNextIndex = (prevQueue, fromIdx, lockScreenOnly) => {
    if (!prevQueue.length) return 0;
    if (lockScreenOnly) {
      for (let step = 1; step <= prevQueue.length; step += 1) {
        const candidate = (fromIdx + step) % prevQueue.length;
        if (!hasVisualDiagram(prevQueue[candidate])) return candidate;
      }
    }
    return (fromIdx + 1) % prevQueue.length;
  };

  const handleRefreshQueue = async () => {
    if (isRefreshingQueue) return;
    resetLocalInteraction();
    setIsRefreshingQueue(true);
    try {
      const freshQueue = await fetchProblemQueueWithFallback({
        level: preferences.level,
        category: preferences.category,
        subjects: preferences.subjects || [],
        count: 10
      });
      onStateChange((prev) => ({
        ...prev,
        queue: freshQueue,
        currentProblemIndex: 0
      }));
    } finally {
      setIsRefreshingQueue(false);
    }
  };

  const handleNextQuestion = () => {
    resetLocalInteraction();
    onStateChange((prev) => ({
      ...prev,
      currentProblemIndex: getNextIndex(prev.queue, displayedIndex, surface === 'lockscreen')
    }));
  };

  const processAnswerResult = (isCorrect, submittedVal) => {
    clearPendingFeedback();
    const answeredProblem = currentProblem;
    const answeredIndex = displayedIndex;
    const stayTextOnly = surface === 'lockscreen';
    setFeedback(isCorrect ? 'correct' : 'incorrect');
    setIsRevealed(true);

    feedbackTimerRef.current = setTimeout(() => {
      feedbackTimerRef.current = null;
      if (isCorrect) {
        onStateChange((prev) => ({
          ...prev,
          streak: prev.streak + 1,
          solvedCount: prev.solvedCount + 1,
          currentProblemIndex: getNextIndex(prev.queue, answeredIndex, stayTextOnly)
        }));
      } else {
        onStateChange((prev) => {
          const existingMistake = prev.mistakeBank.find((m) => m.id === answeredProblem.id);
          const updatedMistakes = existingMistake
            ? prev.mistakeBank
            : [
                ...prev.mistakeBank,
                {
                  id: answeredProblem.id,
                  prompt: answeredProblem.prompt,
                  userAnswer: submittedVal,
                  correctAnswer: answeredProblem.correctAnswer,
                  explanation: answeredProblem.explanation,
                  category: answeredProblem.category,
                  level: answeredProblem.level
                }
              ];
          return {
            ...prev,
            streak: 0,
            mistakeBank: updatedMistakes,
            currentProblemIndex: getNextIndex(prev.queue, answeredIndex, stayTextOnly)
          };
        });
      }
      setIsRevealed(false);
      setSelectedOption(null);
      setTypedAnswer('');
      setFeedback(null);
    }, isCorrect ? 1600 : 2400);
  };

  const handleOptionClick = (option, idx) => {
    if (selectedOption !== null || feedback !== null || !currentProblem) return;
    setSelectedOption(idx);
    const isCorrect = idx === currentProblem.correctIndex;
    processAnswerResult(isCorrect, option);
  };

  const handleOpenEndedSubmit = (e) => {
    e.preventDefault();
    if (!typedAnswer.trim() || feedback !== null || !currentProblem) return;
    const isCorrect = evaluateMathEquivalence(
      typedAnswer,
      currentProblem.correctAnswer,
      currentProblem.acceptableAnswers || []
    );
    processAnswerResult(isCorrect, typedAnswer.trim());
  };

  const handleSelfEvaluation = (isCorrect) => {
    if (feedback !== null || !currentProblem) return;
    processAnswerResult(isCorrect, isCorrect ? currentProblem.correctAnswer : 'Marked for review');
  };

  const isMultipleChoice =
    currentProblem?.options &&
    currentProblem.options.length > 0 &&
    !currentProblem?.isTextInput;

  const isQuietPaused = simulateQuietHours && preferences.quietHoursEnabled && surface !== 'home';

  const statusText = !preferences.lockscreenEnabled
    ? 'Widget Paused'
    : isQuietPaused
      ? 'Quiet Hours'
      : surface === 'notification'
        ? 'Rich Alert'
        : surface === 'home'
          ? 'Home Screen'
          : 'Lemma Active';

  const statusTone = !preferences.lockscreenEnabled || isQuietPaused ? 'paused' : 'active';

  const upcomingSlots = queue.slice(0, 6).map((item, idx) => {
    const offset = ((idx - currentProblemIndex + queue.length) % queue.length) * preferences.refreshIntervalHours;
    return { item, idx, offset };
  });

  const showDiagramInWidget =
    surface !== 'lockscreen' && hasVisualDiagram(currentProblem);

  const surfaceHeading =
    surface === 'notification'
      ? 'Expanded Lock Screen Notification'
      : surface === 'home'
        ? 'Large Home Screen Widget'
        : 'Compact Lock Screen Widget';

  return (
    <div className="studio-layout">
      {/* LEFT / PRIMARY: HARDWARE OLED KEYGUARD & HOME WIDGET SIMULATOR */}
      <div className="studio-device-stage">
        <div className="phone-chassis">
          <div className={`phone-screen ${surface === 'home' ? 'phone-screen--home' : ''}`}>
            {/* STATUS BAR + DYNAMIC ISLAND */}
            <div className="phone-status-bar">
              <span className="mono-num">{formatClock(currentTime)}</span>
              <div className="dynamic-island">
                <span className={`island-dot island-dot--${statusTone}`} aria-hidden="true" />
                <span>{statusText}</span>
              </div>
              <div className="status-right" aria-hidden="true">
                <Wifi size={13} strokeWidth={2} />
                <BatteryFull size={15} strokeWidth={2} />
              </div>
            </div>

            {/* LOCK SCREEN CLOCK (hidden on Home Screen surface) */}
            {surface !== 'home' ? (
              <div className={`keyguard-clock ${surface === 'notification' ? 'keyguard-clock--compact' : ''}`}>
                <div className="keyguard-date">{formatDate(currentTime)}</div>
                <div className="keyguard-time mono-num">{formatClock(currentTime)}</div>
              </div>
            ) : (
              <div className="home-surface-bar">
                <span className="home-surface-label">Home Screen · Large Widget</span>
                <span className="home-surface-meta mono-num">Full Diagram Ready</span>
              </div>
            )}

            {/* WIDGET / NOTIFICATION SLOT */}
            <div className="keyguard-widget-slot">
              {!preferences.lockscreenEnabled ? (
                <div className="oled-widget oled-widget--state">
                  <div className="oled-state-icon">
                    <PauseCircle size={22} strokeWidth={1.75} />
                  </div>
                  <h2 className="oled-state-title">Lock screen display paused</h2>
                  <p className="oled-state-copy">
                    Problems are hidden from your keyguard. Your streak and review queue remain intact.
                  </p>
                  <button
                    type="button"
                    className="oled-btn oled-btn--primary"
                    onClick={() => setLockscreenEnabled(true)}
                  >
                    <Play size={14} strokeWidth={2} aria-hidden="true" />
                    <span>Resume widget</span>
                  </button>
                </div>
              ) : isQuietPaused ? (
                <div className="oled-widget oled-widget--state">
                  <div className="oled-state-icon">
                    <Moon size={22} strokeWidth={1.75} />
                  </div>
                  <h2 className="oled-state-title">Quiet hours active</h2>
                  <p className="oled-state-copy">
                    Widget refreshes are paused from 22:00 to 07:00. Next problem surfaces at 07:00.
                  </p>
                  <button
                    type="button"
                    className="oled-btn oled-btn--ghost"
                    onClick={() => setSimulateQuietHours(false)}
                  >
                    <span>Return to daytime preview</span>
                  </button>
                </div>
              ) : (
                <div className={`oled-widget ${surface === 'notification' ? 'oled-widget--notification' : ''}`}>
                  {surface === 'notification' && (
                    <div className="oled-notif-meta">
                      <span className="oled-notif-app">
                        <Bell size={11} strokeWidth={2.2} aria-hidden="true" />
                        <span>Lemma · Daily Rich Alert</span>
                      </span>
                      <span className="mono-num">now</span>
                    </div>
                  )}

                  <div className="oled-widget-header">
                    <div className="oled-widget-track">
                      <span className="oled-sigma" aria-hidden="true">∑</span>
                      <span>{currentProblem?.category || preferences.category}</span>
                    </div>
                    <button
                      type="button"
                      className="oled-cycle-btn"
                      onClick={handleNextQuestion}
                      title="Skip to next queued problem"
                    >
                      <span>Next</span>
                      <SkipForward size={12} strokeWidth={2} aria-hidden="true" />
                    </button>
                  </div>

                  <div className="oled-problem-body">
                    <div className="oled-subject">
                      {currentProblem?.subject}
                      {getDifficultyLabel(currentProblem?.difficulty)
                        ? ` · ${getDifficultyLabel(currentProblem.difficulty)}`
                        : ''}
                    </div>
                    <h2
                      className="oled-prompt"
                      dangerouslySetInnerHTML={{
                        __html: renderFormattedPrompt(
                          surface === 'lockscreen'
                            ? currentProblem?.shortPrompt || currentProblem?.prompt
                            : currentProblem?.prompt
                        )
                      }}
                    />

                    {showDiagramInWidget && (
                      <DiagramRenderer problem={currentProblem} className="oled-diagram" />
                    )}

                    {surface === 'lockscreen' && hasVisualDiagram(currentProblem) && (
                      <button
                        type="button"
                        className="oled-figure-fallback"
                        onClick={() => setSurface('notification')}
                      >
                        <span>Figure problem · Preview in Rich Alert</span>
                        <ArrowRight size={12} strokeWidth={2} aria-hidden="true" />
                      </button>
                    )}
                  </div>

                  {isMultipleChoice ? (
                    <div className="oled-options-grid">
                      {currentProblem.options.map((opt, idx) => {
                        const isPicked = selectedOption === idx;
                        const isCorrectChoice = idx === currentProblem.correctIndex;
                        let stateClass = '';
                        if (feedback !== null) {
                          if (isPicked && feedback === 'correct') stateClass = 'is-correct';
                          else if (isPicked && feedback === 'incorrect') stateClass = 'is-incorrect';
                          else if (feedback === 'incorrect' && isCorrectChoice) stateClass = 'is-correct-hint';
                        }

                        return (
                          <button
                            key={`${currentProblem.id}-${idx}`}
                            type="button"
                            disabled={feedback !== null}
                            className={`oled-option ${stateClass}`}
                            onClick={() => handleOptionClick(opt, idx)}
                          >
                            <span className="oled-option-key mono-num">
                              {String.fromCharCode(65 + idx)}
                            </span>
                            <span
                              className="oled-option-val math-inline"
                              dangerouslySetInnerHTML={{ __html: renderFormattedPrompt(opt) }}
                            />
                          </button>
                        );
                      })}
                    </div>
                  ) : (
                    <div className="oled-open-ended">
                      <form className="oled-input-row" onSubmit={handleOpenEndedSubmit}>
                        <input
                          type="text"
                          className="oled-answer-input"
                          placeholder="Type answer (e.g. 6π, 1/3, 4)"
                          value={typedAnswer}
                          disabled={feedback !== null}
                          onChange={(e) => setTypedAnswer(e.target.value)}
                          aria-label="Your answer"
                        />
                        <button
                          type="submit"
                          className="oled-submit-btn"
                          disabled={!typedAnswer.trim() || feedback !== null}
                        >
                          Check
                        </button>
                      </form>

                      {!isRevealed ? (
                        <button
                          type="button"
                          className="oled-reveal-link"
                          onClick={() => setIsRevealed(true)}
                        >
                          <Eye size={13} strokeWidth={1.85} aria-hidden="true" />
                          <span>Reveal answer &amp; steps</span>
                        </button>
                      ) : feedback === null ? (
                        <div className="oled-self-eval">
                          <button
                            type="button"
                            className="oled-btn oled-btn--correct"
                            onClick={() => handleSelfEvaluation(true)}
                          >
                            <Check size={14} strokeWidth={2.2} aria-hidden="true" />
                            <span>Got it right</span>
                          </button>
                          <button
                            type="button"
                            className="oled-btn oled-btn--ghost"
                            onClick={() => handleSelfEvaluation(false)}
                          >
                            <X size={14} strokeWidth={2.2} aria-hidden="true" />
                            <span>Log to review</span>
                          </button>
                        </div>
                      ) : null}
                    </div>
                  )}

                  {isMultipleChoice && feedback === null && (
                    <button
                      type="button"
                      className="oled-reveal-link"
                      onClick={() => setIsRevealed((r) => !r)}
                    >
                      {isRevealed ? (
                        <>
                          <EyeOff size={13} strokeWidth={1.85} aria-hidden="true" />
                          <span>Hide solution</span>
                        </>
                      ) : (
                        <>
                          <Eye size={13} strokeWidth={1.85} aria-hidden="true" />
                          <span>Reveal step</span>
                        </>
                      )}
                    </button>
                  )}

                  {isRevealed && (
                    <div className="oled-solution">
                      <div className="oled-solution-ans">
                        <span>Answer:</span>
                        <strong
                          className="mono-num math-inline"
                          dangerouslySetInnerHTML={{
                            __html: renderFormattedPrompt(currentProblem?.correctAnswer)
                          }}
                        />
                      </div>
                      <p
                        className="oled-solution-step"
                        dangerouslySetInnerHTML={{
                          __html: renderFormattedPrompt(currentProblem?.explanation)
                        }}
                      />
                    </div>
                  )}

                  {feedback && (
                    <div className={`oled-feedback oled-feedback--${feedback}`} role="status">
                      {feedback === 'correct' ? (
                        <>
                          <Check size={14} strokeWidth={2.3} aria-hidden="true" />
                          <span>Correct · Streak +1 · Advancing…</span>
                        </>
                      ) : (
                        <>
                          <X size={14} strokeWidth={2.3} aria-hidden="true" />
                          <span>Saved to Mistake Bank · Advancing…</span>
                        </>
                      )}
                    </div>
                  )}
                </div>
              )}
            </div>

            {/* UNLOCK BAR */}
            <button type="button" className="keyguard-unlock" onClick={onUnlock}>
              <span className="home-indicator" aria-hidden="true" />
              <span className="unlock-label">
                <span>Open Dashboard</span>
                <ChevronRight size={13} strokeWidth={2} aria-hidden="true" />
              </span>
            </button>
          </div>
        </div>
      </div>

      {/* RIGHT RAIL: LIVE SIMULATOR WORKBENCH */}
      <aside className="studio-rail" aria-label="Simulator controls">
        <div className="rail-header">
          <h1 className="editorial-heading editorial-heading--compact">Lock Screen Studio</h1>
          <p className="rail-subtitle">
            {surfaceHeading}: Lock Screen stays text-only; diagram questions surface in Rich Alerts and Home Screen widgets.
          </p>
        </div>

        {/* SURFACE SELECTOR */}
        <div className="ledger-panel">
          <div className="panel-section-head">
            <span className="panel-section-title">iPhone Surface</span>
            <span className="mono-meta">Smart Routing</span>
          </div>

          <div className="surface-segmented" role="tablist" aria-label="Select iPhone surface">
            {SURFACES.map((item) => {
              const Icon = item.icon;
              const active = surface === item.id;
              return (
                <button
                  key={item.id}
                  type="button"
                  role="tab"
                  aria-selected={active}
                  className={`surface-seg-btn ${active ? 'is-active' : ''}`}
                  onClick={() => handleSurfaceChange(item.id)}
                >
                  <Icon size={13} strokeWidth={2} aria-hidden="true" />
                  <span>{item.label}</span>
                </button>
              );
            })}
          </div>

          <p className="surface-routing-note">
            {surface === 'lockscreen'
              ? skippedDiagram
                ? 'Skipped a diagram question automatically so the compact Lock Screen widget stays glanceable.'
                : hasDiagramInQueue
                  ? 'Compact Lock Screen filters to text-only questions. Switch to Rich Alert or Home Widget to preview diagram questions.'
                  : 'Compact Lock Screen shows quick, text-only problems with 1-tap AppIntent buttons.'
              : surface === 'notification'
                ? 'Long-pressing a daily alert on the Lock Screen expands the diagram to full width with quick-answer actions—no unlock needed.'
                : 'Large Home Screen widgets display full drafting-grid diagrams alongside the prompt and 2×2 interactive buttons.'}
          </p>
        </div>

        <div className="ledger-panel">
          <div className="panel-row">
            <div>
              <div className="panel-row-title">Keyguard widget display</div>
              <div className="panel-row-desc">Toggle live problem card vs. paused state</div>
            </div>
            <SquashSwitch
              checked={preferences.lockscreenEnabled}
              onChange={setLockscreenEnabled}
              label="Toggle keyguard widget display"
            />
          </div>

          <div className="panel-row">
            <div>
              <div className="panel-row-title">Preview Quiet Hours (22:30)</div>
              <div className="panel-row-desc">
                {preferences.quietHoursEnabled
                  ? 'Simulates the 10 PM – 7 AM refresh pause'
                  : 'Quiet hours are disabled in Settings'}
              </div>
            </div>
            <SquashSwitch
              checked={simulateQuietHours}
              onChange={setSimulateQuietHours}
              label="Preview quiet hours on lock screen"
            />
          </div>

          <div className="panel-row panel-row--actions">
            <button type="button" className="btn btn-primary btn-full" onClick={() => onOpenPractice(displayedIndex)}>
              <span>Open in Practice Sheet</span>
              <ArrowRight size={15} strokeWidth={1.9} aria-hidden="true" />
            </button>
          </div>
        </div>

        <div className="ledger-panel">
          <div className="panel-section-head">
            <span className="panel-section-title">Widget Timeline Queue</span>
            <div className="panel-section-tools">
              <span className="mono-meta">
                <Clock size={12} strokeWidth={2} aria-hidden="true" />
                Every {preferences.refreshIntervalHours}h
              </span>
              <button
                type="button"
                className="timeline-refresh-btn"
                onClick={handleRefreshQueue}
                title="Draw a fresh queue (includes diagram problems for this track)"
              >
                <RefreshCw size={12} strokeWidth={2} aria-hidden="true" />
                <span>Refresh</span>
              </button>
            </div>
          </div>

          <div className="timeline-list">
            {upcomingSlots.map(({ item, idx, offset }) => {
              const isCurrent = idx === displayedIndex;
              const isDiagram = hasVisualDiagram(item);
              return (
                <button
                  key={item.id}
                  type="button"
                  className={`timeline-item ${isCurrent ? 'is-current' : ''}`}
                  onClick={() => handleSelectQueueProblem(idx)}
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
                  {isDiagram && (
                    <span className="timeline-badge">Figure</span>
                  )}
                </button>
              );
            })}
          </div>
        </div>
      </aside>
    </div>
  );
}
