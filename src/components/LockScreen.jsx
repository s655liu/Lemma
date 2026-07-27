import React, { useState, useEffect } from 'react';
import { renderFormattedPrompt } from '../utils/mathEvaluator';

export default function LockScreen({ appState, onStateChange, onUnlock }) {
  const { queue, currentProblemIndex, preferences, streak, solvedCount } = appState;
  const currentProblem = queue[currentProblemIndex] || queue[0];

  const [isRevealed, setIsRevealed] = useState(false);
  const [selectedOption, setSelectedOption] = useState(null);
  const [feedback, setFeedback] = useState(null); // 'correct' | 'incorrect'
  const [currentTime, setCurrentTime] = useState(new Date());

  useEffect(() => {
    const timer = setInterval(() => setCurrentTime(new Date()), 1000);
    return () => clearInterval(timer);
  }, []);

  const formatTime = (date) => {
    return date.toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' });
  };

  const formatDate = (date) => {
    return date.toLocaleDateString([], { weekday: 'long', month: 'short', day: 'numeric' });
  };

  const toggleLockscreenWidget = () => {
    onStateChange({
      ...appState,
      preferences: {
        ...preferences,
        lockscreenEnabled: !preferences.lockscreenEnabled
      }
    });
  };

  // Next Question Button Handler
  const handleNextQuestion = () => {
    const nextIndex = (currentProblemIndex + 1) % queue.length;
    onStateChange({
      ...appState,
      currentProblemIndex: nextIndex
    });
    setIsRevealed(false);
    setSelectedOption(null);
    setFeedback(null);
  };

  // Multiple Choice Handler
  const handleOptionClick = (option, idx) => {
    if (selectedOption !== null) return;

    setSelectedOption(idx);
    const isCorrect = idx === currentProblem.correctIndex;
    processAnswerResult(isCorrect, option);
  };

  // Self-Evaluation Handler for Open-Ended / Non-Multiple Choice Problems
  const handleSelfEvaluation = (isCorrect) => {
    processAnswerResult(isCorrect, 'Self Evaluated');
  };

  // Core Result Processor
  const processAnswerResult = (isCorrect, submittedVal) => {
    if (isCorrect) {
      setFeedback('correct');
      setTimeout(() => {
        const nextIndex = (currentProblemIndex + 1) % queue.length;
        onStateChange({
          ...appState,
          streak: streak + 1,
          solvedCount: solvedCount + 1,
          currentProblemIndex: nextIndex
        });
        setIsRevealed(false);
        setSelectedOption(null);
        setFeedback(null);
      }, 1400);
    } else {
      setFeedback('incorrect');
      const existingMistake = appState.mistakeBank.find(m => m.id === currentProblem.id);
      const updatedMistakes = existingMistake 
        ? appState.mistakeBank 
        : [
            ...appState.mistakeBank,
            {
              id: currentProblem.id,
              prompt: currentProblem.prompt,
              userAnswer: submittedVal,
              correctAnswer: currentProblem.correctAnswer,
              explanation: currentProblem.explanation,
              category: currentProblem.category,
              level: currentProblem.level
            }
          ];

      setTimeout(() => {
        const nextIndex = (currentProblemIndex + 1) % queue.length;
        onStateChange({
          ...appState,
          streak: 0,
          mistakeBank: updatedMistakes,
          currentProblemIndex: nextIndex
        });
        setIsRevealed(false);
        setSelectedOption(null);
        setFeedback(null);
      }, 1800);
    }
  };

  const isMultipleChoice = currentProblem?.options && currentProblem?.options.length > 0 && !currentProblem?.isTextInput;

  return (
    <div className="lockscreen-viewport">
      {/* PHONE FRAME & WALLPAPER */}
      <div className="phone-device glass-border">
        {/* STATUS BAR */}
        <div className="phone-status-bar">
          <span className="status-time">{formatTime(currentTime)}</span>
          <div className="dynamic-island-pill">
            <span className={`pill-dot ${preferences.lockscreenEnabled ? 'green' : 'paused'}`}></span>
            <span className="pill-text">{preferences.lockscreenEnabled ? 'Math Lock Active' : 'Widget Paused'}</span>
          </div>
          <div className="status-icons">
            <span>5G</span>
            <span>100%</span>
          </div>
        </div>

        {/* CLOCK & DATE */}
        <div className="lockscreen-header">
          <div className="lockscreen-date">{formatDate(currentTime)}</div>
          <div className="lockscreen-time">{formatTime(currentTime)}</div>
        </div>

        {/* WIDGETKIT INTERACTIVE LOCK SCREEN WIDGET */}
        <div className="widget-container">
          {preferences.lockscreenEnabled ? (
            <div className="widget-card glass-panel">
              <div className="widget-header">
                <div className="widget-badge">
                  <span className="badge-icon">∑</span>
                  <span className="badge-text">{currentProblem?.category || 'Math Lock'}</span>
                </div>
                <button
                  type="button"
                  className="btn-next-question-pill"
                  onClick={handleNextQuestion}
                  title="Cycle to next question"
                >
                  Next Problem →
                </button>
              </div>

              <div className="widget-problem-section">
                <div className="widget-subject-tag">{currentProblem?.subject}</div>

                {/* FORMATTED MATH PROMPT */}
                <h2
                  className="widget-prompt"
                  dangerouslySetInnerHTML={{ __html: renderFormattedPrompt(currentProblem?.prompt) }}
                />

                {/* SVG DIAGRAM SUPPORT */}
                {currentProblem?.diagramSvg && (
                  <div
                    className="widget-diagram-container"
                    dangerouslySetInnerHTML={{ __html: sanitizeSvg(currentProblem.diagramSvg) }}
                  />
                )}
              </div>

              {/* RENDER MULTIPLE CHOICE OR OPEN-ENDED MENTAL SOLVE BUTTONS */}
              {isMultipleChoice ? (
                /* MULTIPLE CHOICE GRID (A, B, C, D) */
                <div className="widget-options-grid">
                  {currentProblem?.options.map((opt, idx) => {
                    let btnClass = 'widget-option-btn';
                    if (selectedOption === idx) {
                      btnClass += feedback === 'correct' ? ' correct-btn' : ' incorrect-btn';
                    }

                    return (
                      <button
                        key={opt}
                        type="button"
                        className={btnClass}
                        onClick={() => handleOptionClick(opt, idx)}
                      >
                        <span className="opt-letter">{String.fromCharCode(65 + idx)}</span>
                        <span className="opt-text">{opt}</span>
                      </button>
                    );
                  })}
                </div>
              ) : (
                /* OPEN-ENDED / NON-MULTIPLE CHOICE: REVEAL & MENTAL EVALUATION BUTTONS */
                <div className="open-ended-actions">
                  {!isRevealed ? (
                    <button
                      type="button"
                      className="btn-primary full-btn"
                      onClick={() => setIsRevealed(true)}
                    >
                      💡 Reveal Answer & Solution
                    </button>
                  ) : (
                    <div className="self-eval-buttons">
                      <button
                        type="button"
                        className="btn-eval-correct"
                        onClick={() => handleSelfEvaluation(true)}
                      >
                        ✓ I Got It Right (+1)
                      </button>
                      <button
                        type="button"
                        className="btn-eval-incorrect"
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
                    Answer: <strong>{currentProblem?.correctAnswer}</strong>
                  </div>
                  <div
                    className="exp-step"
                    dangerouslySetInnerHTML={{ __html: renderFormattedPrompt(currentProblem?.explanation) }}
                  />
                </div>
              )}

              {/* FEEDBACK OVERLAY */}
              {feedback && (
                <div className={`feedback-banner ${feedback}`}>
                  {feedback === 'correct' ? '🎉 Correct! +1 Streak' : '❌ Logged to Review Queue'}
                </div>
              )}
            </div>
          ) : (
            <div className="widget-card glass-panel paused-widget">
              <div className="widget-header">
                <div className="widget-badge">
                  <span className="badge-icon">⏸</span>
                  <span className="badge-text">Lock Screen Display Disabled</span>
                </div>
              </div>
              <p className="paused-desc">
                Math problems are hidden on your lock screen. Your streak is saved.
              </p>
              <button type="button" className="btn-primary full-btn" onClick={toggleLockscreenWidget}>
                ▶ Re-enable Lock Screen Widget
              </button>
            </div>
          )}
        </div>

        {/* UNLOCK BOTTOM BAR */}
        <div className="lockscreen-bottom-bar" onClick={onUnlock}>
          <div className="swipe-indicator"></div>
          <p className="unlock-hint">Tap or Swipe to Open App Dashboard →</p>
        </div>
      </div>
    </div>
  );
}
