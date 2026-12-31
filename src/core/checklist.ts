export interface ChecklistItem {
  id: string;
  category: string;
  title: string;
  detail: string;
}

export const PHASE_01_CHECKLIST: ChecklistItem[] = [
  {
    id: 'renderer-baseline',
    category: 'Nativo',
    title: 'Baseline Mobile configurado em project.godot',
    detail: 'Verificado estaticamente; pendente de execução real no Godot 4.8-stable.',
  },
  {
    id: 'core-autoloads',
    category: 'Nativo',
    title: 'Autoloads centrais revisados e corrigidos',
    detail: 'GameManager, SceneManager, SettingsManager e InputRouter auditados.',
  },
  {
    id: 'input-router',
    category: 'Nativo',
    title: 'Conflitos de InputMap corrigidos',
    detail: 'Sprint/Slide, Aim/Pause e índices de gamepad corrigidos; falta teste em hardware.',
  },
  {
    id: 'persistent-settings',
    category: 'Nativo',
    title: 'SettingsManager com validação e recuperação',
    detail: 'Allowlist de preset, proteção contra float inválido e reset_to_defaults().',
  },
  {
    id: 'diagnostic-scene',
    category: 'Nativo',
    title: 'Camera3D e diagnóstico em boot.tscn',
    detail: 'Câmera adicionada e saída runtime expandida; falta execução F5 na engine.',
  },
  {
    id: 'web-separation',
    category: 'Arquitetura',
    title: 'Protótipo Web separado do projeto nativo',
    detail: 'Three.js preservado apenas como referência visual de HUD e cenário industrial.',
  },
];

const CHECKLIST_KEY = 'project_blackout.checklist.v2';

export function loadChecklistState(): Record<string, boolean> {
  try {
    const raw = window.localStorage.getItem(CHECKLIST_KEY);
    if (!raw) {
      return {
        'renderer-baseline': false,
        'core-autoloads': false,
        'input-router': false,
        'persistent-settings': false,
        'diagnostic-scene': false,
        'web-separation': true,
      };
    }
    return JSON.parse(raw) as Record<string, boolean>;
  } catch {
    return {
      'web-separation': true,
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
