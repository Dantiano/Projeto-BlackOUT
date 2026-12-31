import React, { useEffect, useState } from 'react';
import {
  Check,
  ChevronDown,
  ChevronUp,
  Cpu,
  Download,
  Gamepad2,
  ListChecks,
  RotateCcw,
  Sliders,
  Trash2,
  Volume2,
  Eye,
} from 'lucide-react';
import { EventBus, type LogEntry } from '../core/EventBus';
import { AUTOLOAD_SUBSYSTEMS, GameState, type BootDiagnostics, type CameraPreset } from '../core/GameState';
import { InputRouter, type InputActionName, type InputSnapshot } from '../core/InputRouter';
import {
  SettingsManager,
  type BlackoutSettings,
  type LightingMode,
  type RendererProfile,
  type ShadowQuality,
} from '../core/SettingsManager';
import { loadChecklistState, PHASE_01_CHECKLIST, saveChecklistState } from '../core/checklist';
import { playCalibrationPing } from '../core/audio';
import { VirtualStick } from './VirtualStick';

type DockTab = 'scene' | 'input' | 'settings' | 'autoloads' | 'checklist';

interface ControlDockProps {
  onSelectPreset: (preset: CameraPreset) => void;
}

const CAMERA_LABELS: { id: CameraPreset; label: string }[] = [
  { id: 'overview', label: 'Overview' },
  { id: 'rig', label: 'Calibration Rig' },
  { id: 'grid', label: 'Floor Grid' },
  { id: 'sightline', label: 'Sightline' },
];

const ACTION_BUTTONS: { id: InputActionName; label: string; keyHint: string }[] = [
  { id: 'fire', label: 'Fire', keyHint: 'E' },
  { id: 'aim', label: 'Aim', keyHint: 'Q' },
  { id: 'jump', label: 'Jump', keyHint: 'Space' },
  { id: 'crouch', label: 'Crouch', keyHint: 'C' },
  { id: 'sprint', label: 'Sprint', keyHint: 'Shift' },
  { id: 'reload', label: 'Reload', keyHint: 'R' },
  { id: 'pause', label: 'Pause', keyHint: 'Esc' },
];

export const ControlDock: React.FC<ControlDockProps> = ({ onSelectPreset }) => {
  const [collapsed, setCollapsed] = useState(false);
  const [activeTab, setActiveTab] = useState<DockTab>('scene');
  const [activePreset, setActivePreset] = useState<CameraPreset>(GameState.cameraPreset);
  const [settings, setSettings] = useState<BlackoutSettings>(SettingsManager.get());
  const [diagnostics, setDiagnostics] = useState<BootDiagnostics>(GameState.diagnostics);
  const [inputState, setInputState] = useState<InputSnapshot>(InputRouter.getSnapshot());
  const [eventLog, setEventLog] = useState<LogEntry[]>(EventBus.getHistory());
  const [checklist, setChecklist] = useState<Record<string, boolean>>(() => loadChecklistState());
  const [exportNote, setExportNote] = useState<string | null>(null);

  useEffect(() => {
    const unsubSettings = SettingsManager.subscribe(setSettings);
    const unsubDiag = GameState.subscribeDiagnostics(setDiagnostics);
    const unsubInput = InputRouter.subscribe(setInputState);
    const unsubLog = EventBus.subscribeHistory(setEventLog);

    const onKeyDown = (e: KeyboardEvent) => {
      const target = e.target as HTMLElement | null;
      if (target && (target.tagName === 'INPUT' || target.tagName === 'TEXTAREA')) return;
      if (e.code === 'KeyH') {
        setCollapsed((prev) => !prev);
      }
    };
    window.addEventListener('keydown', onKeyDown);

    return () => {
      unsubSettings();
      unsubDiag();
      unsubInput();
      unsubLog();
      window.removeEventListener('keydown', onKeyDown);
    };
  }, []);

  const handlePreset = (preset: CameraPreset) => {
    setActivePreset(preset);
    onSelectPreset(preset);
  };

  const handleProfile = (profile: RendererProfile) => {
    SettingsManager.applyPreset(profile);
  };

  const handleToggleCheck = (id: string) => {
    setChecklist((prev) => {
      const next = { ...prev, [id]: !prev[id] };
      saveChecklistState(next);
      EventBus.emit('checklist:toggled', { id, done: next[id] }, `Checklist: ${id} → ${next[id] ? 'done' : 'open'}`);
      return next;
    });
  };

  const handleExport = () => {
    const json = SettingsManager.exportJson();
    if (navigator.clipboard && typeof navigator.clipboard.writeText === 'function') {
      void navigator.clipboard.writeText(json).then(
        () => {
          setExportNote('Settings JSON copied to clipboard');
          window.setTimeout(() => setExportNote(null), 2600);
        },
        () => {
          setExportNote('Clipboard unavailable in this context');
          window.setTimeout(() => setExportNote(null), 2600);
        },
      );
    } else {
      setExportNote('Clipboard unavailable in this context');
      window.setTimeout(() => setExportNote(null), 2600);
    }
  };

  const completedCount = PHASE_01_CHECKLIST.filter((item) => checklist[item.id]).length;

  const tabs: { id: DockTab; label: string; icon: React.ReactNode }[] = [
    { id: 'scene', label: 'Boot Scene', icon: <Eye className="w-3.5 h-3.5" /> },
    { id: 'input', label: 'Input Router', icon: <Gamepad2 className="w-3.5 h-3.5" /> },
    { id: 'settings', label: 'Settings', icon: <Sliders className="w-3.5 h-3.5" /> },
    { id: 'autoloads', label: 'Autoloads', icon: <Cpu className="w-3.5 h-3.5" /> },
    { id: 'checklist', label: 'Checklist', icon: <ListChecks className="w-3.5 h-3.5" /> },
  ];

  return (
    <div
      className="fixed bottom-4 left-1/2 -translate-x-1/2 z-20 flex flex-col items-center pointer-events-none"
      style={{ width: 'min(960px, 95vw)' }}
    >
      {/* Collapse / Expand toggle handle */}
      <button
        type="button"
        onClick={() => setCollapsed((c) => !c)}
        className="pointer-events-auto mb-1.5 inline-flex items-center gap-1.5 px-3 py-1 rounded-t-md text-[11px] font-medium text-[#cbd5e1] border border-white/10 hover:text-white hover:border-white/25 transition-colors whitespace-nowrap shrink-0 cursor-pointer"
        style={{ backgroundColor: 'rgba(18, 22, 30, 0.92)' }}
      >
        {collapsed ? <ChevronUp className="w-3.5 h-3.5" /> : <ChevronDown className="w-3.5 h-3.5" />}
        <span>{collapsed ? 'Show Controls' : 'Hide Controls'}</span>
      </button>

      {/* Main Dock Surface */}
      <div
        className={`pointer-events-auto w-full rounded-xl border border-white/10 overflow-hidden transition-all duration-200 ${
          collapsed ? 'opacity-0 translate-y-4 pointer-events-none max-h-0 border-transparent' : 'opacity-100 translate-y-0 max-h-[340px]'
        }`}
        style={{ backgroundColor: 'rgba(16, 20, 28, 0.92)' }}
      >
        {/* Tab Bar */}
        <div className="flex items-center justify-between gap-3 px-3 py-2 border-b border-white/10 overflow-x-auto dock-scroll">
          <div className="flex items-center gap-1">
            {tabs.map((tab) => {
              const isActive = activeTab === tab.id;
              return (
                <button
                  key={tab.id}
                  type="button"
                  onClick={() => setActiveTab(tab.id)}
                  className={`inline-flex items-center gap-1.5 px-3 py-1.5 rounded-md text-xs font-medium transition-colors whitespace-nowrap shrink-0 cursor-pointer ${
                    isActive
                      ? 'bg-[#f59e0b]/15 text-[#fcd34d] border border-[#f59e0b]/40'
                      : 'text-[#8f9bb0] hover:text-[#e6ecf2] border border-transparent'
                  }`}
                >
                  {tab.icon}
                  <span>{tab.label}</span>
                </button>
              );
            })}
          </div>

          {/* Quiet unboxed live WebGL summary */}
          <div className="hidden sm:flex items-center gap-2 text-[11px] font-mono-tabular text-[#8f9bb0] whitespace-nowrap shrink-0 pr-1">
            <span>{diagnostics.fps} FPS</span>
            <span aria-hidden="true">·</span>
            <span>{diagnostics.drawCalls} calls</span>
            <span aria-hidden="true">·</span>
            <span>{diagnostics.triangles.toLocaleString()} tris</span>
          </div>
        </div>

        {/* Active Panel Content */}
        <div className="p-4 max-h-[250px] overflow-y-auto dock-scroll">
          {activeTab === 'scene' && (
            <div className="grid grid-cols-1 md:grid-cols-12 gap-4">
              {/* Camera presets */}
              <div className="md:col-span-5 space-y-2">
                <div className="text-[11px] font-medium text-[#8f9bb0]">Camera Presets</div>
                <div className="flex flex-wrap gap-1.5">
                  {CAMERA_LABELS.map((c) => (
                    <button
                      key={c.id}
                      type="button"
                      onClick={() => handlePreset(c.id)}
                      className={`px-3 py-1.5 rounded-md text-xs font-medium transition-colors whitespace-nowrap shrink-0 cursor-pointer ${
                        activePreset === c.id
                          ? 'bg-[#e6ecf2] text-[#0e1116]'
                          : 'bg-white/5 text-[#cbd5e1] hover:bg-white/10'
                      }`}
                    >
                      {c.label}
                    </button>
                  ))}
                </div>
                <div className="text-[11px] text-[#667287] pt-1">
                  Drag to orbit, scroll to zoom. Press WASD or use Input Router pads to steer the calibration rig.
                </div>
              </div>

              {/* Renderer profile & overlays */}
              <div className="md:col-span-4 space-y-2">
                <div className="text-[11px] font-medium text-[#8f9bb0]">Renderer Baseline & Overlays</div>
                <div className="flex items-center gap-1.5">
                  {(['mobile', 'desktop'] as RendererProfile[]).map((p) => (
                    <button
                      key={p}
                      type="button"
                      onClick={() => handleProfile(p)}
                      className={`px-3 py-1.5 rounded-md text-xs font-medium capitalize transition-colors whitespace-nowrap shrink-0 cursor-pointer ${
                        settings.rendererProfile === p
                          ? 'bg-[#f59e0b] text-[#0e1116]'
                          : 'bg-white/5 text-[#cbd5e1] hover:bg-white/10'
                      }`}
                    >
                      {p}
                    </button>
                  ))}
                  {(['studio', 'lowlight'] as LightingMode[]).map((mode) => (
                    <button
                      key={mode}
                      type="button"
                      onClick={() => SettingsManager.update('lightingMode', mode)}
                      className={`px-2.5 py-1.5 rounded-md text-xs font-medium transition-colors whitespace-nowrap shrink-0 cursor-pointer ${
                        settings.lightingMode === mode
                          ? 'bg-white/20 text-white'
                          : 'bg-white/5 text-[#8f9bb0] hover:text-[#e6ecf2]'
                      }`}
                    >
                      {mode === 'studio' ? 'Studio' : 'Low Light'}
                    </button>
                  ))}
                </div>
                <div className="flex flex-wrap gap-3 pt-1 text-xs text-[#cbd5e1]">
                  <label className="inline-flex items-center gap-1.5 cursor-pointer">
                    <input
                      type="checkbox"
                      checked={settings.showFloorGrid}
                      onChange={(e) => SettingsManager.update('showFloorGrid', e.target.checked)}
                      className="accent-[#f59e0b]"
                    />
                    <span>Grid</span>
                  </label>
                  <label className="inline-flex items-center gap-1.5 cursor-pointer">
                    <input
                      type="checkbox"
                      checked={settings.showAxes}
                      onChange={(e) => SettingsManager.update('showAxes', e.target.checked)}
                      className="accent-[#f59e0b]"
                    />
                    <span>Axes</span>
                  </label>
                  <label className="inline-flex items-center gap-1.5 cursor-pointer">
                    <input
                      type="checkbox"
                      checked={settings.showBounds}
                      onChange={(e) => SettingsManager.update('showBounds', e.target.checked)}
                      className="accent-[#f59e0b]"
                    />
                    <span>Bounds</span>
                  </label>
                </div>
              </div>

              {/* Live WebGL Metrics */}
              <div className="md:col-span-3 space-y-1.5 text-xs">
                <div className="text-[11px] font-medium text-[#8f9bb0]">Live Diagnostics</div>
                <div className="grid grid-cols-2 gap-x-3 gap-y-1 font-mono-tabular">
                  <span className="text-[#667287]">Frame</span>
                  <span className="text-right text-[#e6ecf2]">{diagnostics.frameTimeMs} ms</span>
                  <span className="text-[#667287]">DPR</span>
                  <span className="text-right text-[#e6ecf2]">{diagnostics.pixelRatio.toFixed(2)}</span>
                  <span className="text-[#667287]">Viewport</span>
                  <span className="text-right text-[#e6ecf2]">
                    {diagnostics.viewportWidth}×{diagnostics.viewportHeight}
                  </span>
                  <span className="text-[#667287]">Assets</span>
                  <span className="text-right text-[#e6ecf2]">
                    {diagnostics.geometries}G · {diagnostics.textures}T
                  </span>
                </div>
                <div className="text-[10px] text-[#667287] truncate pt-0.5" title={diagnostics.gpuRenderer}>
                  {diagnostics.isSoftwareGl ? 'Software WebGL' : 'GPU'} · {diagnostics.gpuRenderer}
                </div>
              </div>
            </div>
          )}

          {activeTab === 'input' && (
            <div className="flex flex-col md:flex-row md:items-center justify-between gap-4">
              <div className="flex flex-wrap items-center gap-6">
                <VirtualStick stick="move" label="Move" valueX={inputState.move.x} valueY={inputState.move.y} />
                <VirtualStick stick="look" label="Look" valueX={inputState.look.x} valueY={inputState.look.y} />
              </div>

              <div className="flex-1 space-y-2.5">
                <div className="flex items-center justify-between text-[11px] text-[#8f9bb0]">
                  <span>Normalized Actions</span>
                  <span className="font-mono-tabular text-[#cbd5e1] capitalize">
                    Source: {inputState.activeDevice}
                    {inputState.gamepadName ? ` · ${inputState.gamepadName}` : ''}
                  </span>
                </div>
                <div className="flex flex-wrap gap-1.5">
                  {ACTION_BUTTONS.map((btn) => {
                    const active = inputState.actions[btn.id];
                    return (
                      <button
                        key={btn.id}
                        type="button"
                        onPointerDown={() => InputRouter.setVirtualAction(btn.id, true)}
                        onPointerUp={() => InputRouter.setVirtualAction(btn.id, false)}
                        onPointerLeave={() => InputRouter.setVirtualAction(btn.id, false)}
                        onPointerCancel={() => InputRouter.setVirtualAction(btn.id, false)}
                        className={`px-2.5 py-1.5 rounded-md text-xs font-medium border transition-colors whitespace-nowrap shrink-0 cursor-pointer touch-none ${
                          active
                            ? 'bg-[#f59e0b] text-[#0e1116] border-[#fcd34d]'
                            : 'bg-white/5 text-[#cbd5e1] border-white/10 hover:bg-white/10'
                        }`}
                      >
                        {btn.label}
                        <span className={`ml-1.5 text-[10px] font-mono-tabular ${active ? 'text-[#0e1116]/70' : 'text-[#667287]'}`}>
                          {btn.keyHint}
                        </span>
                      </button>
                    );
                  })}
                </div>
              </div>
            </div>
          )}

          {activeTab === 'settings' && (
            <div className="space-y-3">
              <div className="grid grid-cols-2 md:grid-cols-4 gap-x-5 gap-y-3 text-xs">
                <label className="space-y-1 block">
                  <div className="flex justify-between text-[#8f9bb0]">
                    <span>Field of View</span>
                    <span className="font-mono-tabular text-[#e6ecf2]">{settings.fov}°</span>
                  </div>
                  <input
                    type="range"
                    min={55}
                    max={110}
                    step={1}
                    value={settings.fov}
                    onChange={(e) => SettingsManager.update('fov', Number(e.target.value))}
                    className="w-full"
                  />
                </label>

                <label className="space-y-1 block">
                  <div className="flex justify-between text-[#8f9bb0]">
                    <span>Sensitivity</span>
                    <span className="font-mono-tabular text-[#e6ecf2]">{settings.sensitivity.toFixed(1)}×</span>
                  </div>
                  <input
                    type="range"
                    min={0.2}
                    max={3.0}
                    step={0.1}
                    value={settings.sensitivity}
                    onChange={(e) => SettingsManager.update('sensitivity', Number(e.target.value))}
                    className="w-full"
                  />
                </label>

                <label className="space-y-1 block">
                  <div className="flex justify-between text-[#8f9bb0]">
                    <span>Exposure</span>
                    <span className="font-mono-tabular text-[#e6ecf2]">{settings.exposure.toFixed(2)}</span>
                  </div>
                  <input
                    type="range"
                    min={0.65}
                    max={1.55}
                    step={0.02}
                    value={settings.exposure}
                    onChange={(e) => SettingsManager.update('exposure', Number(e.target.value))}
                    className="w-full"
                  />
                </label>

                <label className="space-y-1 block">
                  <div className="flex justify-between text-[#8f9bb0]">
                    <span>Fog Density</span>
                    <span className="font-mono-tabular text-[#e6ecf2]">{settings.fogDensity.toFixed(3)}</span>
                  </div>
                  <input
                    type="range"
                    min={0}
                    max={0.05}
                    step={0.002}
                    value={settings.fogDensity}
                    onChange={(e) => SettingsManager.update('fogDensity', Number(e.target.value))}
                    className="w-full"
                  />
                </label>

                <label className="space-y-1 block">
                  <div className="flex justify-between text-[#8f9bb0]">
                    <span>Pixel Ratio Cap</span>
                    <span className="font-mono-tabular text-[#e6ecf2]">{settings.targetPixelRatio.toFixed(1)}×</span>
                  </div>
                  <input
                    type="range"
                    min={1.0}
                    max={2.0}
                    step={0.1}
                    value={settings.targetPixelRatio}
                    onChange={(e) => SettingsManager.update('targetPixelRatio', Number(e.target.value))}
                    className="w-full"
                  />
                </label>

                <label className="space-y-1 block">
                  <div className="flex justify-between text-[#8f9bb0]">
                    <span>Audio Volume</span>
                    <span className="font-mono-tabular text-[#e6ecf2]">{Math.round(settings.audioVolume * 100)}%</span>
                  </div>
                  <input
                    type="range"
                    min={0}
                    max={1}
                    step={0.05}
                    value={settings.audioVolume}
                    onChange={(e) => SettingsManager.update('audioVolume', Number(e.target.value))}
                    className="w-full"
                  />
                </label>

                <div className="space-y-1">
                  <div className="text-[#8f9bb0]">Shadow Tier</div>
                  <div className="flex gap-1">
                    {(['off', 'medium', 'high'] as ShadowQuality[]).map((tier) => (
                      <button
                        key={tier}
                        type="button"
                        onClick={() => SettingsManager.update('shadowQuality', tier)}
                        className={`flex-1 py-1 rounded text-[11px] font-medium capitalize cursor-pointer ${
                          settings.shadowQuality === tier
                            ? 'bg-[#f59e0b] text-[#0e1116]'
                            : 'bg-white/5 text-[#cbd5e1] hover:bg-white/10'
                        }`}
                      >
                        {tier}
                      </button>
                    ))}
                  </div>
                </div>

                <label className="flex items-center gap-2 pt-4 cursor-pointer text-[#cbd5e1]">
                  <input
                    type="checkbox"
                    checked={settings.invertY}
                    onChange={(e) => SettingsManager.update('invertY', e.target.checked)}
                    className="accent-[#f59e0b]"
                  />
                  <span>Invert Y Axis</span>
                </label>
              </div>

              <div className="flex flex-wrap items-center justify-between gap-2 pt-2 border-t border-white/10">
                <div className="text-[11px] text-[#667287]">
                  {exportNote ?? 'Saved automatically in browser storage.'}
                </div>
                <div className="flex items-center gap-2">
                  <button
                    type="button"
                    onClick={() => playCalibrationPing(660)}
                    className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-md text-xs font-medium bg-white/5 text-[#cbd5e1] hover:bg-white/10 whitespace-nowrap shrink-0 cursor-pointer"
                  >
                    <Volume2 className="w-3.5 h-3.5" />
                    <span>Test Audio</span>
                  </button>
                  <button
                    type="button"
                    onClick={handleExport}
                    className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-md text-xs font-medium bg-white/5 text-[#cbd5e1] hover:bg-white/10 whitespace-nowrap shrink-0 cursor-pointer"
                  >
                    <Download className="w-3.5 h-3.5" />
                    <span>Copy JSON</span>
                  </button>
                  <button
                    type="button"
                    onClick={() => SettingsManager.reset()}
                    className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-md text-xs font-medium bg-white/5 text-[#cbd5e1] hover:bg-white/10 whitespace-nowrap shrink-0 cursor-pointer"
                  >
                    <RotateCcw className="w-3.5 h-3.5" />
                    <span>Reset</span>
                  </button>
                </div>
              </div>
            </div>
          )}

          {activeTab === 'autoloads' && (
            <div className="grid grid-cols-1 md:grid-cols-12 gap-4">
              <div className="md:col-span-6 space-y-2">
                <div className="text-[11px] font-medium text-[#8f9bb0]">Referência Web × Autoloads Nativos (Godot 4.8)</div>
                <div className="divide-y divide-white/10 border border-white/10 rounded-lg overflow-hidden">
                  {AUTOLOAD_SUBSYSTEMS.map((sub) => (
                    <div key={sub.name} className="px-3 py-2 bg-black/20 flex items-start justify-between gap-3">
                      <div className="min-w-0">
                        <div className="text-xs font-medium text-[#e6ecf2]">{sub.name}</div>
                        <div className="text-[11px] text-[#8f9bb0] leading-snug">{sub.role}</div>
                      </div>
                      <span className="text-[10px] font-mono-tabular text-[#667287] whitespace-nowrap shrink-0">
                        {sub.godotEquivalent.replace('res://', '')}
                      </span>
                    </div>
                  ))}
                </div>
              </div>

              <div className="md:col-span-6 space-y-2">
                <div className="flex items-center justify-between">
                  <div className="text-[11px] font-medium text-[#8f9bb0]">EventBus Log ({eventLog.length})</div>
                  <button
                    type="button"
                    onClick={() => EventBus.clearHistory()}
                    className="inline-flex items-center gap-1 text-[11px] text-[#8f9bb0] hover:text-white cursor-pointer"
                  >
                    <Trash2 className="w-3 h-3" />
                    <span>Clear</span>
                  </button>
                </div>
                <div className="border border-white/10 rounded-lg bg-black/25 max-h-[156px] overflow-y-auto dock-scroll divide-y divide-white/5">
                  {eventLog.length === 0 ? (
                    <div className="px-3 py-4 text-xs text-[#667287]">No events recorded yet.</div>
                  ) : (
                    eventLog.map((entry) => (
                      <div key={entry.id} className="px-3 py-1.5 flex items-center gap-2 text-[11px] font-mono-tabular">
                        <span className="text-[#667287] shrink-0">{entry.timestamp}</span>
                        <span className="text-[#f59e0b] shrink-0">{entry.channel}</span>
                        <span className="text-[#cbd5e1] truncate">{entry.detail}</span>
                      </div>
                    ))
                  )}
                </div>
              </div>
            </div>
          )}

          {activeTab === 'checklist' && (
            <div className="space-y-3">
              <div className="flex flex-wrap items-center justify-between gap-2 text-xs">
                <div className="text-[#8f9bb0]">
                  Referência visual Web de <span className="text-[#e6ecf2] font-medium">Dantiano/Projeto-BlackOUT</span>. Validação nativa exige Godot 4.8-stable.
                </div>
                <div className="font-mono-tabular text-[#e6ecf2]">
                  {completedCount} / {PHASE_01_CHECKLIST.length} complete
                </div>
              </div>

              <div className="grid grid-cols-1 md:grid-cols-2 gap-2">
                {PHASE_01_CHECKLIST.map((item) => {
                  const done = Boolean(checklist[item.id]);
                  return (
                    <button
                      key={item.id}
                      type="button"
                      onClick={() => handleToggleCheck(item.id)}
                      className={`text-left px-3 py-2 rounded-lg border transition-colors flex items-start gap-2.5 cursor-pointer ${
                        done
                          ? 'bg-[#f59e0b]/10 border-[#f59e0b]/35'
                          : 'bg-black/20 border-white/10 hover:border-white/25'
                      }`}
                    >
                      <span
                        className={`mt-0.5 w-4 h-4 rounded border flex items-center justify-center shrink-0 ${
                          done
                            ? 'bg-[#f59e0b] border-[#f59e0b] text-[#0e1116]'
                            : 'border-white/25 text-transparent'
                        }`}
                      >
                        <Check className="w-3 h-3" strokeWidth={3} />
                      </span>
                      <div className="min-w-0">
                        <div className="text-xs font-medium text-[#e6ecf2]">
                          {item.title}
                          <span className="ml-2 text-[10px] font-normal text-[#667287]">{item.category}</span>
                        </div>
                        <div className="text-[11px] text-[#8f9bb0] leading-snug">{item.detail}</div>
                      </div>
                    </button>
                  );
                })}
              </div>
            </div>
          )}
        </div>
      </div>
    </div>
  );
};
