import React, { useEffect, useRef, useState } from 'react';
import { ControlDock } from './components/ControlDock';
import { type CameraPreset } from './core/GameState';
import { InputRouter } from './core/InputRouter';
import { BootSceneController } from './scene/BootScene';

export const App: React.FC = () => {
  const canvasMountRef = useRef<HTMLDivElement>(null);
  const sceneRef = useRef<BootSceneController | null>(null);
  const [contextLost, setContextLost] = useState(false);

  useEffect(() => {
    InputRouter.start();
    const mount = canvasMountRef.current;
    if (mount) {
      sceneRef.current = new BootSceneController(mount, setContextLost);
    }

    return () => {
      sceneRef.current?.dispose();
      sceneRef.current = null;
      InputRouter.stop();
    };
  }, []);

  const handleSelectPreset = (preset: CameraPreset) => {
    sceneRef.current?.setCameraPreset(preset);
  };

  return (
    <div className="relative w-screen h-screen overflow-hidden bg-[#0e1116]">
      {/* Isolated WebGL viewport mount */}
      <div ref={canvasMountRef} className="fixed inset-0 w-full h-full" />

      {/* Minimal top-left title overlay */}
      <header className="fixed top-5 left-6 z-10 pointer-events-none select-none">
        <h1 className="font-display text-xl sm:text-2xl font-bold tracking-tight text-[#e6ecf2] leading-none">
          Project Blackout
        </h1>
        <p className="mt-1.5 text-xs text-[#8f9bb0] tracking-wide">
          Protótipo Visual Web (Referência Three.js) · Não substitui Godot 4.8 nativo
        </p>
      </header>

      {/* Graceful WebGL context-loss fallback */}
      {contextLost && (
        <div className="fixed inset-0 z-30 flex items-center justify-center bg-[#0e1116]/95 p-6">
          <div className="max-w-sm text-center space-y-2 border border-white/10 rounded-xl p-6 bg-[#141922]">
            <h2 className="font-display text-lg font-semibold text-[#e6ecf2]">WebGL context lost</h2>
            <p className="text-xs text-[#8f9bb0]">
              The graphics context was interrupted. Waiting for restoration or reload the page.
            </p>
          </div>
        </div>
      )}

      {/* Unified collapsible bottom control dock */}
      <ControlDock onSelectPreset={handleSelectPreset} />
    </div>
  );
};

export default App;
