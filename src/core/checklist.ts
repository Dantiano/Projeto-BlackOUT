export interface ChecklistItem {
  id: string;
  category: string;
  title: string;
  detail: string;
}

export const PHASE_01_CHECKLIST: ChecklistItem[] = [
  {
    id: 'renderer-baseline',
    category: 'Renderer',
    title: 'Mobile & Desktop renderer baseline',
    detail: 'ACES Filmic tone mapping, SRGB output, pixel ratio cap, and configurable shadow tier.',
  },
  {
    id: 'core-autoloads',
    category: 'Architecture',
    title: 'Core autoload singletons initialized',
    detail: 'EventBus, GameState, SettingsManager, and InputRouter decoupled from UI rendering.',
  },
  {
    id: 'input-router',
    category: 'Input',
    title: 'Device-agnostic InputRouter verified',
    detail: 'Normalized Move/Look vectors and action flags across Keyboard, Touch pads, and Gamepad API.',
  },
  {
    id: 'persistent-settings',
    category: 'Persistence',
    title: 'Settings persist across reloads',
    detail: 'Schema-versioned localStorage save/load, Mobile/Desktop preset switch, reset, and JSON export.',
  },
  {
    id: 'diagnostic-scene',
    category: 'Scene',
    title: 'Diagnostic boot scene renders cleanly',
    detail: 'Calibration rig, distance markers, horizon fog, procedural textures, and live WebGL metrics.',
  },
  {
    id: 'scope-boundary',
    category: 'Scope',
    title: 'Phase 01 boundary preserved',
    detail: 'No weapons, combat loops, bots, or production maps added ahead of Phase 02.',
  },
];

const CHECKLIST_KEY = 'project_blackout.checklist.v1';

export function loadChecklistState(): Record<string, boolean> {
  try {
    const raw = window.localStorage.getItem(CHECKLIST_KEY);
    if (!raw) {
      return {
        'renderer-baseline': true,
        'core-autoloads': true,
        'input-router': false,
        'persistent-settings': false,
        'diagnostic-scene': true,
        'scope-boundary': true,
      };
    }
    return JSON.parse(raw) as Record<string, boolean>;
  } catch {
    return {
      'renderer-baseline': true,
      'core-autoloads': true,
      'diagnostic-scene': true,
      'scope-boundary': true,
    };
  }
}

export function saveChecklistState(state: Record<string, boolean>): void {
  try {
    window.localStorage.setItem(CHECKLIST_KEY, JSON.stringify(state));
  } catch {
    // ignore storage errors
  }
}
