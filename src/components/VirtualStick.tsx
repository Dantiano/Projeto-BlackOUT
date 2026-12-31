import React, { useRef, useState } from 'react';
import { InputRouter } from '../core/InputRouter';

interface VirtualStickProps {
  stick: 'move' | 'look';
  label: string;
  valueX: number;
  valueY: number;
}

export const VirtualStick: React.FC<VirtualStickProps> = ({ stick, label, valueX, valueY }) => {
  const padRef = useRef<HTMLDivElement>(null);
  const [dragging, setDragging] = useState(false);

  const updateFromPointer = (clientX: number, clientY: number) => {
    const el = padRef.current;
    if (!el) return;
    const rect = el.getBoundingClientRect();
    const cx = rect.left + rect.width / 2;
    const cy = rect.top + rect.height / 2;
    const maxR = rect.width / 2 - 14;
    let dx = (clientX - cx) / maxR;
    let dy = -(clientY - cy) / maxR;
    const len = Math.hypot(dx, dy);
    if (len > 1) {
      dx /= len;
      dy /= len;
    }
    InputRouter.setVirtualStick(stick, dx, dy);
  };

  const handlePointerDown = (e: React.PointerEvent<HTMLDivElement>) => {
    e.currentTarget.setPointerCapture(e.pointerId);
    setDragging(true);
    updateFromPointer(e.clientX, e.clientY);
  };

  const handlePointerMove = (e: React.PointerEvent<HTMLDivElement>) => {
    if (!dragging) return;
    updateFromPointer(e.clientX, e.clientY);
  };

  const handlePointerUp = () => {
    setDragging(false);
    InputRouter.setVirtualStick(stick, 0, 0);
  };

  const knobX = valueX * 30;
  const knobY = -valueY * 30;

  return (
    <div className="flex items-center gap-3">
      <div
        ref={padRef}
        role="application"
        aria-label={`${label} virtual analog stick`}
        onPointerDown={handlePointerDown}
        onPointerMove={handlePointerMove}
        onPointerUp={handlePointerUp}
        onPointerCancel={handlePointerUp}
        className="relative w-24 h-24 rounded-full border border-white/15 bg-black/40 touch-none cursor-crosshair shrink-0 flex items-center justify-center"
      >
        <div className="absolute inset-x-3 top-1/2 h-px bg-white/10" />
        <div className="absolute inset-y-3 left-1/2 w-px bg-white/10" />
        <div
          style={{ transform: `translate(${knobX}px, ${knobY}px)` }}
          className={`w-8 h-8 rounded-full border transition-colors ${
            dragging || Math.hypot(valueX, valueY) > 0.05
              ? 'bg-[#f59e0b]/90 border-[#fcd34d]'
              : 'bg-white/15 border-white/30'
          }`}
        />
      </div>
      <div className="text-xs space-y-1 min-w-[78px]">
        <div className="font-medium text-[#e6ecf2]">{label}</div>
        <div className="font-mono-tabular text-[#8f9bb0]">
          X {valueX >= 0 ? '+' : ''}
          {valueX.toFixed(2)}
        </div>
        <div className="font-mono-tabular text-[#8f9bb0]">
          Y {valueY >= 0 ? '+' : ''}
          {valueY.toFixed(2)}
        </div>
      </div>
    </div>
  );
};
