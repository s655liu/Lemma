import React, { useState, useEffect } from 'react';
import OnboardingFlow from './components/OnboardingFlow';
import LockScreen from './components/LockScreen';
import MainApp from './components/MainApp';
import { loadAppState, saveAppState } from './store/appStore';
import { generateProblemQueue } from './engine/proceduralEngine';
import './styles/index.css';

export default function App() {
  const [appState, setAppState] = useState(() => loadAppState());
  const [viewMode, setViewMode] = useState('lockscreen'); // 'lockscreen' | 'mainapp'

  useEffect(() => {
    saveAppState(appState);
  }, [appState]);

  const handleOnboardingComplete = (preferences) => {
    const freshQueue = generateProblemQueue(preferences.level, preferences.category, 10);
    const updated = {
      ...appState,
      isOnboarded: true,
      preferences,
      queue: freshQueue,
      currentProblemIndex: 0
    };
    setAppState(updated);
    setViewMode('lockscreen');
  };

  const handleResetOnboarding = () => {
    setAppState({
      ...appState,
      isOnboarded: false
    });
  };

  if (!appState.isOnboarded) {
    return (
      <div className="app-root">
        <OnboardingFlow onComplete={handleOnboardingComplete} />
      </div>
    );
  }

  return (
    <div className="app-root">
      {viewMode === 'lockscreen' ? (
        <LockScreen
          appState={appState}
          onStateChange={setAppState}
          onUnlock={() => setViewMode('mainapp')}
        />
      ) : (
        <MainApp
          appState={appState}
          onStateChange={setAppState}
          onReturnToLockscreen={() => setViewMode('lockscreen')}
          onResetOnboarding={handleResetOnboarding}
        />
      )}
    </div>
  );
}
