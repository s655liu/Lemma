import React, { useState, useEffect, useRef, useLayoutEffect } from 'react';
import {
  Smartphone,
  LayoutGrid,
  PenLine,
  BookOpenCheck,
  SlidersHorizontal,
  Flame,
  CheckCircle2
} from 'lucide-react';
import OnboardingFlow from './components/OnboardingFlow';
import LockScreen from './components/LockScreen';
import MainApp from './components/MainApp';
import { loadAppState, saveAppState } from './store/appStore';
import { fetchProblemQueueWithFallback } from './lib/problemRepository';
import './styles/index.css';

const NAV_ITEMS = [
  { id: 'lockscreen', label: 'Lock Screen', Icon: Smartphone },
  { id: 'dashboard', label: 'Dashboard', Icon: LayoutGrid },
  { id: 'practice', label: 'Practice', Icon: PenLine },
  { id: 'mistakes', label: 'Mistakes', Icon: BookOpenCheck },
  { id: 'settings', label: 'Settings', Icon: SlidersHorizontal }
];

export default function App() {
  const [appState, setAppState] = useState(() => loadAppState());
  const [activeView, setActiveView] = useState('lockscreen');
  const [practiceStartIndex, setPracticeStartIndex] = useState(0);

  const navTrackRef = useRef(null);
  const tabRefs = useRef({});
  const [pillStyle, setPillStyle] = useState({ left: 0, width: 0, ready: false });

  useEffect(() => {
    saveAppState(appState);
  }, [appState]);

  const hydratedKeyRef = useRef('');

  // Hydrate initial queue asynchronously if user is already onboarded with a procedural bootstrap queue
  useEffect(() => {
    if (!appState.isOnboarded) return;
    const isBootstrapQueue =
      !appState.queue.length ||
      (appState.preferences.level !== 'foundations' &&
        appState.queue.every((p) => String(p.id).startsWith('hs_proc_')));
    if (!isBootstrapQueue) return;

    const key = `${appState.preferences.level}|${appState.preferences.category}|${(appState.preferences.subjects || []).join(',')}`;
    if (hydratedKeyRef.current === key) return;
    hydratedKeyRef.current = key;

    let cancelled = false;
    fetchProblemQueueWithFallback({
      level: appState.preferences.level,
      category: appState.preferences.category,
      subjects: appState.preferences.subjects || [],
      count: 10
    }).then((freshQueue) => {
      if (cancelled || !freshQueue.length) return;
      setAppState((prev) => ({
        ...prev,
        queue: freshQueue,
        currentProblemIndex: 0
      }));
    });

    return () => {
      cancelled = true;
    };
  }, [appState.isOnboarded, appState.preferences.level, appState.preferences.category, appState.preferences.subjects, appState.queue]);

  useLayoutEffect(() => {
    if (!appState.isOnboarded) return;
    const updateNavPill = () => {
      const track = navTrackRef.current;
      const activeEl = tabRefs.current[activeView];
      if (!track || !activeEl) return;
      setPillStyle({
        left: activeEl.offsetLeft,
        width: activeEl.offsetWidth,
        ready: true
      });
    };
    updateNavPill();
    window.addEventListener('resize', updateNavPill);
    return () => window.removeEventListener('resize', updateNavPill);
  }, [activeView, appState.isOnboarded, appState.mistakeBank.length]);

  const handleOnboardingComplete = async (preferences) => {
    const mergedPreferences = {
      ...appState.preferences,
      ...preferences,
      lockscreenEnabled: appState.preferences?.lockscreenEnabled ?? true,
      notificationsEnabled: appState.preferences?.notificationsEnabled ?? true,
      quietHoursEnabled: appState.preferences?.quietHoursEnabled ?? true
    };
    const freshQueue = await fetchProblemQueueWithFallback({
      level: mergedPreferences.level,
      category: mergedPreferences.category,
      subjects: mergedPreferences.subjects || [],
      count: 10
    });
    setAppState((prev) => ({
      ...prev,
      isOnboarded: true,
      preferences: mergedPreferences,
      queue: freshQueue,
      currentProblemIndex: 0
    }));
    setPracticeStartIndex(0);
    setActiveView('lockscreen');
  };

  const handleResetOnboarding = () => {
    setAppState((prev) => ({
      ...prev,
      isOnboarded: false
    }));
  };

  const handleOpenPracticeAt = (index = 0) => {
    setPracticeStartIndex(index);
    setActiveView('practice');
  };

  if (!appState.isOnboarded) {
    return (
      <div className="app-shell app-shell--onboarding">
        <OnboardingFlow onComplete={handleOnboardingComplete} />
      </div>
    );
  }

  return (
    <div className="app-shell">
      <header className="top-bar">
        <div className="top-bar-inner">
          <button
            type="button"
            className="brand-lockup"
            onClick={() => setActiveView('lockscreen')}
          >
            <span className="brand-mark" aria-hidden="true">∑</span>
            <span className="brand-wordmark">Lemma</span>
          </button>

          <nav className="segmented-nav" aria-label="Primary navigation">
            <div className="segmented-nav-track" ref={navTrackRef}>
              {pillStyle.ready && (
                <span
                  className="segmented-nav-pill"
                  aria-hidden="true"
                  style={{
                    transform: `translateX(${pillStyle.left}px)`,
                    width: `${pillStyle.width}px`
                  }}
                />
              )}
              {NAV_ITEMS.map(({ id, label, Icon }) => {
                const isActive = activeView === id;
                const badgeCount = id === 'mistakes' ? appState.mistakeBank.length : 0;
                return (
                  <button
                    key={id}
                    ref={(el) => {
                      tabRefs.current[id] = el;
                    }}
                    type="button"
                    aria-current={isActive ? 'page' : undefined}
                    className={`segmented-nav-btn ${isActive ? 'is-active' : ''}`}
                    onClick={() => setActiveView(id)}
                  >
                    <Icon size={15} strokeWidth={1.85} aria-hidden="true" />
                    <span>{label}</span>
                    {badgeCount > 0 && (
                      <span className="nav-count" aria-label={`${badgeCount} mistakes`}>
                        {badgeCount}
                      </span>
                    )}
                  </button>
                );
              })}
            </div>
          </nav>

          <div className="top-bar-metrics" aria-label="Study progress">
            <div className="metric-chip" title="Current streak">
              <Flame size={14} strokeWidth={1.9} className="metric-chip-accent" aria-hidden="true" />
              <span className="mono-num">{appState.streak}</span>
            </div>
            <div className="metric-chip" title="Total problems solved">
              <CheckCircle2 size={14} strokeWidth={1.85} aria-hidden="true" />
              <span className="mono-num">{appState.solvedCount}</span>
            </div>
          </div>
        </div>
      </header>

      <main className="workspace-main">
        {activeView === 'lockscreen' ? (
          <LockScreen
            appState={appState}
            onStateChange={setAppState}
            onUnlock={() => setActiveView('dashboard')}
            onOpenPractice={handleOpenPracticeAt}
          />
        ) : (
          <MainApp
            activeTab={activeView}
            onTabChange={setActiveView}
            practiceStartIndex={practiceStartIndex}
            appState={appState}
            onStateChange={setAppState}
            onReturnToLockscreen={() => setActiveView('lockscreen')}
            onResetOnboarding={handleResetOnboarding}
          />
        )}
      </main>
    </div>
  );
}
