import React, { useState, useRef, useEffect } from 'react';

export function SquashSwitch({ checked, onChange, label, id }) {
  return (
    <button
      id={id}
      type="button"
      role="switch"
      aria-checked={checked}
      aria-label={label}
      className={`squash-switch ${checked ? 'is-checked' : ''}`}
      onClick={() => onChange(!checked)}
    >
      <span className="squash-thumb" aria-hidden="true" />
    </button>
  );
}

export function HoldConfirmButton({
  label,
  holdingLabel = 'Keep holding...',
  onConfirm,
  durationMs = 950,
  className = '',
  icon = null,
  disabled = false
}) {
  const [holding, setHolding] = useState(false);
  const [confirmed, setConfirmed] = useState(false);
  const timerRef = useRef(null);
  const resetRef = useRef(null);

  useEffect(() => {
    return () => {
      if (timerRef.current) clearTimeout(timerRef.current);
      if (resetRef.current) clearTimeout(resetRef.current);
    };
  }, []);

  const startHold = () => {
    if (disabled || holding) return;
    setHolding(true);
    setConfirmed(false);
    timerRef.current = setTimeout(() => {
      timerRef.current = null;
      setHolding(false);
      setConfirmed(true);
      onConfirm();
      resetRef.current = setTimeout(() => setConfirmed(false), 1200);
    }, durationMs);
  };

  const cancelHold = () => {
    if (timerRef.current) {
      clearTimeout(timerRef.current);
      timerRef.current = null;
    }
    setHolding(false);
  };

  const handleKeyDown = (e) => {
    if ((e.key === 'Enter' || e.key === ' ') && !e.repeat) {
      e.preventDefault();
      startHold();
    }
  };

  const handleKeyUp = (e) => {
    if (e.key === 'Enter' || e.key === ' ') {
      e.preventDefault();
      cancelHold();
    }
  };

  return (
    <button
      type="button"
      disabled={disabled}
      className={`hold-confirm-btn ${holding ? 'is-holding' : ''} ${confirmed ? 'is-confirmed' : ''} ${className}`}
      style={{ '--hold-duration': `${durationMs}ms` }}
      onPointerDown={startHold}
      onPointerUp={cancelHold}
      onPointerLeave={cancelHold}
      onPointerCancel={cancelHold}
      onKeyDown={handleKeyDown}
      onKeyUp={handleKeyUp}
      onBlur={cancelHold}
    >
      <span className="hold-fill" aria-hidden="true" />
      <span className="hold-content">
        {icon}
        <span>{confirmed ? 'Done' : holding ? holdingLabel : label}</span>
      </span>
    </button>
  );
}
