import { EventBus } from './EventBus';

export type RendererProfile = 'mobile' | 'desktop';
export type ShadowQuality = 'off' | 'medium' | 'high';
export type LightingMode = 'studio' | 'lowlight';

export interface BlackoutSettings {
  schemaVersion: number;
  rendererProfile: RendererProfile;
  fov: number;
  sensitivity: number;
  invertY: boolean;
  shadowQuality: ShadowQuality;
  exposure: number;
  fogDensity: number;
  targetPixelRatio: number;
  audioVolume: number;
  showFloorGrid: boolean;
  showAxes: boolean;
  showBounds: boolean;
  lightingMode: LightingMode;
}

const STORAGE_KEY = 'project_blackout.settings.v1';

export const MOBILE_DEFAULTS: BlackoutSettings = {
  schemaVersion: 1,
  rendererProfile: 'mobile',
  fov: 72,
  sensitivity: 1.0,
  invertY: false,
  shadowQuality: 'medium',
  exposure: 1.08,
  fogDensity: 0.018,
  targetPixelRatio: 1.5,
  audioVolume: 0.5,
  showFloorGrid: true,
  showAxes: true,
  showBounds: true,
  lightingMode: 'studio',
};

export const DESKTOP_DEFAULTS: BlackoutSettings = {
  ...MOBILE_DEFAULTS,
  rendererProfile: 'desktop',
  fov: 78,
  shadowQuality: 'high',
  targetPixelRatio: 2.0,
  exposure: 1.12,
};

function clamp(v: number, min: number, max: number): number {
  return Math.min(max, Math.max(min, v));
}

function sanitizeSettings(raw: Partial<BlackoutSettings>): BlackoutSettings {
  const profile: RendererProfile = raw.rendererProfile === 'desktop' ? 'desktop' : 'mobile';
  const base = profile === 'desktop' ? DESKTOP_DEFAULTS : MOBILE_DEFAULTS;
  const shadow: ShadowQuality =
    raw.shadowQuality === 'off' || raw.shadowQuality === 'medium' || raw.shadowQuality === 'high'
      ? raw.shadowQuality
      : base.shadowQuality;
  const lightingMode: LightingMode = raw.lightingMode === 'lowlight' ? 'lowlight' : 'studio';

  return {
    schemaVersion: 1,
    rendererProfile: profile,
    fov: clamp(typeof raw.fov === 'number' ? raw.fov : base.fov, 55, 110),
    sensitivity: clamp(typeof raw.sensitivity === 'number' ? raw.sensitivity : base.sensitivity, 0.2, 3.0),
    invertY: typeof raw.invertY === 'boolean' ? raw.invertY : base.invertY,
    shadowQuality: shadow,
    exposure: clamp(typeof raw.exposure === 'number' ? raw.exposure : base.exposure, 0.65, 1.55),
    fogDensity: clamp(typeof raw.fogDensity === 'number' ? raw.fogDensity : base.fogDensity, 0, 0.05),
    targetPixelRatio: clamp(
      typeof raw.targetPixelRatio === 'number' ? raw.targetPixelRatio : base.targetPixelRatio,
      1.0,
      2.0,
    ),
    audioVolume: clamp(typeof raw.audioVolume === 'number' ? raw.audioVolume : base.audioVolume, 0, 1),
    showFloorGrid: typeof raw.showFloorGrid === 'boolean' ? raw.showFloorGrid : base.showFloorGrid,
    showAxes: typeof raw.showAxes === 'boolean' ? raw.showAxes : base.showAxes,
    showBounds: typeof raw.showBounds === 'boolean' ? raw.showBounds : base.showBounds,
    lightingMode,
  };
}

class SettingsManagerSingleton {
  private current: BlackoutSettings;
  private subscribers = new Set<(settings: BlackoutSettings) => void>();

  constructor() {
    this.current = this.load();
  }

  private load(): BlackoutSettings {
    try {
      const raw = window.localStorage.getItem(STORAGE_KEY);
      if (!raw) return { ...MOBILE_DEFAULTS };
      return sanitizeSettings(JSON.parse(raw) as Partial<BlackoutSettings>);
    } catch {
      return { ...MOBILE_DEFAULTS };
    }
  }

  private persist(): void {
    try {
      window.localStorage.setItem(STORAGE_KEY, JSON.stringify(this.current));
    } catch {
      // Storage unavailable (private mode or quota exceeded)
    }
  }

  get(): BlackoutSettings {
    return this.current;
  }

  update<K extends keyof BlackoutSettings>(key: K, value: BlackoutSettings[K]): void {
    const next = sanitizeSettings({ ...this.current, [key]: value });
    this.current = next;
    this.persist();
    this.notify();
    if (typeof value === 'string' || typeof value === 'number' || typeof value === 'boolean') {
      EventBus.emit('settings:changed', { key, value }, `${key} = ${String(value)}`);
    }
    if (key === 'lightingMode') {
      EventBus.emit('lighting:changed', { mode: next.lightingMode }, `Lighting preset: ${next.lightingMode}`);
    }
  }

  applyPreset(profile: RendererProfile): void {
    const base = profile === 'desktop' ? DESKTOP_DEFAULTS : MOBILE_DEFAULTS;
    this.current = {
      ...base,
      sensitivity: this.current.sensitivity,
      invertY: this.current.invertY,
      audioVolume: this.current.audioVolume,
      showFloorGrid: this.current.showFloorGrid,
      showAxes: this.current.showAxes,
      showBounds: this.current.showBounds,
      lightingMode: this.current.lightingMode,
    };
    this.persist();
    this.notify();
    EventBus.emit('settings:reset', { profile }, `Applied ${profile} renderer preset`);
  }

  reset(): void {
    this.current = { ...MOBILE_DEFAULTS };
    this.persist();
    this.notify();
    EventBus.emit('settings:reset', { profile: 'mobile' }, 'Reset all settings to Mobile baseline');
  }

  exportJson(): string {
    return JSON.stringify(this.current, null, 2);
  }

  importJson(raw: string): boolean {
    try {
      const parsed = JSON.parse(raw) as Partial<BlackoutSettings>;
      this.current = sanitizeSettings(parsed);
      this.persist();
      this.notify();
      EventBus.emit('settings:reset', { profile: this.current.rendererProfile }, 'Imported settings JSON');
      return true;
    } catch {
      return false;
    }
  }

  subscribe(listener: (settings: BlackoutSettings) => void): () => void {
    this.subscribers.add(listener);
    listener(this.current);
    return () => {
      this.subscribers.delete(listener);
    };
  }

  private notify(): void {
    this.subscribers.forEach((fn) => fn(this.current));
  }
}

export const SettingsManager = new SettingsManagerSingleton();
