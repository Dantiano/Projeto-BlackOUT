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
    name: 'EventBus (Web Demo)',
    role: 'Barramento pub/sub apenas do protótipo Web; no Godot usa-se sinais nativos nos Autoloads.',
    status: 'active',
    godotEquivalent: 'Sinais GDScript nativos',
  },
  {
    name: 'GameState (Web Demo)',
    role: 'Estado visual da cena Web; equivalente nativo é o GameManager.',
    status: 'active',
    godotEquivalent: 'res://scripts/core/game_manager.gd',
  },
  {
    name: 'SettingsManager (Web Demo)',
    role: 'Persistência localStorage do protótipo; nativo usa ConfigFile em user://.',
    status: 'active',
    godotEquivalent: 'res://scripts/core/settings_manager.gd',
  },
  {
    name: 'InputRouter (Web Demo)',
    role: 'Visualizador Web de teclado/touch/gamepad; nativo usa InputMap em Godot.',
    status: 'active',
    godotEquivalent: 'res://scripts/input/input_router.gd',
  },
  {
    name: 'SceneManager (Nativo)',
    role: 'Transições centralizadas com lock assíncrono (presente no projeto Godot 4.8).',
    status: 'ready',
    godotEquivalent: 'res://scripts/core/scene_manager.gd',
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
