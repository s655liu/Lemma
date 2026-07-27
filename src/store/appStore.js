// State Management Store for Math Lock App

import { generateProblemQueue, generateProblem } from '../engine/proceduralEngine';

const STORAGE_KEY = 'math_lock_app_state_v1';

const defaultState = {
  isOnboarded: false,
  preferences: {
    level: 'highschool', // Default: High School
    category: 'SAT/ACT Prep',
    subjects: ['Heart of Algebra', 'Quadratics'],
    refreshIntervalHours: 12, // Default: 12h (options: 3, 6, 12, 24)
    lockscreenEnabled: true, // Toggle displaying problems on lockscreen widget
    notificationsEnabled: true, // Push notification reminders
    quietHoursEnabled: true, // Pause widget updates from 10 PM - 7 AM
  },
  streak: 3,
  solvedCount: 14,
  mistakeBank: [
    {
      id: 'demo_mistake_1',
      prompt: 'If 3x + 7 = 22, what is the value of x?',
      userAnswer: '6',
      correctAnswer: '5',
      explanation: '3x = 15 ⟹ x = 5',
      category: 'SAT/ACT Prep',
      level: 'highschool'
    }
  ],
  queue: [],
  currentProblemIndex: 0,
  lastRefreshTime: Date.now()
};

export function loadAppState() {
  try {
    const dataStr = localStorage.getItem(STORAGE_KEY);
    if (dataStr) {
      const state = JSON.parse(dataStr);
      // Ensure new preference defaults exist
      state.preferences = {
        lockscreenEnabled: true,
        notificationsEnabled: true,
        quietHoursEnabled: true,
        ...state.preferences
      };
      if (!state.queue || state.queue.length === 0) {
        state.queue = generateProblemQueue(
          state.preferences?.level || 'highschool',
          state.preferences?.category || 'SAT/ACT Prep',
          10
        );
      }
      return state;
    }
  } catch (e) {
    console.error('Error loading app state:', e);
  }
  
  // Return initialized default state with fresh problem queue
  const initial = { ...defaultState };
  initial.queue = generateProblemQueue(initial.preferences.level, initial.preferences.category, 10);
  return initial;
}

export function saveAppState(state) {
  try {
    localStorage.setItem(STORAGE_KEY, JSON.stringify(state));
  } catch (e) {
    console.error('Error saving app state:', e);
  }
}
