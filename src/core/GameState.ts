import { EventBus } from './EventBus';

export type CameraPreset = 'overview' | 'rig' | 'grid' | 'sightline';

export interface SubsystemEntry {
  name: string;
  role: string;
  status: 'ready' | 'active' | 'initializing';
  godotEquivalent: string;
}

export interface BootDiagnostics {
  fps: number;
  frameTimeMs: number;
  drawCalls: number;
  triangles: number;
  geometries: number;
  textures: number;
  pixelRatio: number;
  viewportWidth: number;
  viewportHeight: number;
  gpuRenderer: string;
  isSoftwareGl: boolean;
}

export const AUTOLOAD_SUBSYSTEMS: SubsystemEntry[] = [
  {
    name: 'EventBus',
    role: 'Typed publish/subscribe messaging between subsystems and HUD.',
    status: 'active',
    godotEquivalent: 'res://autoload/event_bus.gd',
  },
  {
    name: 'GameState',
    role: 'Tracks boot phase, camera preset, and runtime diagnostics.',
    status: 'active',
    godotEquivalent: 'res://autoload/game_state.gd',
  },
  {
    name: 'SettingsManager',
    role: 'Schema-validated localStorage settings with Mobile/Desktop presets.',
    status: 'active',
    godotEquivalent: 'res://autoload/settings_manager.gd',
  },
  {
    name: 'InputRouter',
    role: 'Unifies Keyboard, Touch virtual pads, and Gamepad API into normalized actions.',
    status: 'active',
    godotEquivalent: 'res://autoload/input_router.gd',
  },
];

class GameStateSingleton {
  public readonly bootTimeMs = performance.now();
  public bootPhase: 'initializing' | 'ready' = 'initializing';
  public cameraPreset: CameraPreset = 'overview';
  public diagnostics: BootDiagnostics = {
    fps: 0,
    frameTimeMs: 0,
    drawCalls: 0,
    triangles: 0,
    geometries: 0,
    textures: 0,
    pixelRatio: 1,
    viewportWidth: 0,
    viewportHeight: 0,
    gpuRenderer: 'Initializing…',
    isSoftwareGl: false,
  };

  private diagListeners = new Set<(d: BootDiagnostics) => void>();

  markReady(rendererProfile: string, isSoftwareGl: boolean): void {
    this.bootPhase = 'ready';
    EventBus.emit(
      'boot:ready',
      { rendererProfile, isSoftwareGl },
      `Boot complete (${rendererProfile}, ${isSoftwareGl ? 'Software WebGL' : 'Hardware GPU'})`,
    );
  }

  setCameraPreset(preset: CameraPreset): void {
    this.cameraPreset = preset;
    EventBus.emit('camera:preset', { preset }, `Camera preset → ${preset}`);
  }

  updateDiagnostics(next: BootDiagnostics): void {
    this.diagnostics = next;
    this.diagListeners.forEach((fn) => fn(next));
  }

  subscribeDiagnostics(listener: (d: BootDiagnostics) => void): () => void {
    this.diagListeners.add(listener);
    listener(this.diagnostics);
    return () => {
      this.diagListeners.delete(listener);
    };
  }
}

export const GameState = new GameStateSingleton();
