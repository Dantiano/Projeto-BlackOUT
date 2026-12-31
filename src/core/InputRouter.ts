import { EventBus } from './EventBus';

export type InputDeviceType = 'keyboard' | 'touch' | 'gamepad';

export type InputActionName =
  | 'fire'
  | 'aim'
  | 'jump'
  | 'crouch'
  | 'sprint'
  | 'reload'
  | 'pause';

export interface Vec2 {
  x: number;
  y: number;
}

export interface InputSnapshot {
  activeDevice: InputDeviceType;
  move: Vec2;
  look: Vec2;
  actions: Record<InputActionName, boolean>;
  gamepadName: string | null;
}

const KEY_BINDINGS: Record<string, InputActionName> = {
  Space: 'jump',
  KeyC: 'crouch',
  ControlLeft: 'crouch',
  ShiftLeft: 'sprint',
  KeyR: 'reload',
  Escape: 'pause',
  KeyE: 'fire',
  KeyQ: 'aim',
};

const EMPTY_ACTIONS: Record<InputActionName, boolean> = {
  fire: false,
  aim: false,
  jump: false,
  crouch: false,
  sprint: false,
  reload: false,
  pause: false,
};

function applyDeadzone(value: number, dz = 0.14): number {
  return Math.abs(value) < dz ? 0 : value;
}

class InputRouterSingleton {
  private activeDevice: InputDeviceType = 'keyboard';
  private pressedKeys = new Set<string>();
  private virtualMove: Vec2 = { x: 0, y: 0 };
  private virtualLook: Vec2 = { x: 0, y: 0 };
  private virtualActions: Record<InputActionName, boolean> = { ...EMPTY_ACTIONS };
  private gamepadName: string | null = null;
  private listeners = new Set<(snapshot: InputSnapshot) => void>();
  private started = false;
  private rafId = 0;
  private lastEmitHash = '';
  private snapshot: InputSnapshot = {
    activeDevice: 'keyboard',
    move: { x: 0, y: 0 },
    look: { x: 0, y: 0 },
    actions: { ...EMPTY_ACTIONS },
    gamepadName: null,
  };

  start(): void {
    if (this.started || typeof window === 'undefined') return;
    this.started = true;
    window.addEventListener('keydown', this.handleKeyDown);
    window.addEventListener('keyup', this.handleKeyUp);
    window.addEventListener('blur', this.handleBlur);
    window.addEventListener('gamepadconnected', this.handleGamepadConnected);
    window.addEventListener('gamepaddisconnected', this.handleGamepadDisconnected);
    this.poll();
  }

  stop(): void {
    if (!this.started) return;
    this.started = false;
    window.removeEventListener('keydown', this.handleKeyDown);
    window.removeEventListener('keyup', this.handleKeyUp);
    window.removeEventListener('blur', this.handleBlur);
    window.removeEventListener('gamepadconnected', this.handleGamepadConnected);
    window.removeEventListener('gamepaddisconnected', this.handleGamepadDisconnected);
    cancelAnimationFrame(this.rafId);
  }

  getSnapshot(): InputSnapshot {
    return this.snapshot;
  }

  subscribe(listener: (snapshot: InputSnapshot) => void): () => void {
    this.listeners.add(listener);
    listener(this.snapshot);
    return () => {
      this.listeners.delete(listener);
    };
  }

  setVirtualStick(stick: 'move' | 'look', x: number, y: number): void {
    const cx = Math.max(-1, Math.min(1, x));
    const cy = Math.max(-1, Math.min(1, y));
    if (stick === 'move') {
      this.virtualMove.x = cx;
      this.virtualMove.y = cy;
    } else {
      this.virtualLook.x = cx;
      this.virtualLook.y = cy;
    }
    if (Math.abs(cx) > 0.02 || Math.abs(cy) > 0.02) {
      this.setActiveDevice('touch');
    }
    this.recompute();
  }

  setVirtualAction(action: InputActionName, pressed: boolean): void {
    if (this.virtualActions[action] !== pressed) {
      this.virtualActions[action] = pressed;
      this.setActiveDevice('touch');
      EventBus.emit('input:action', { action, pressed, source: 'touch' }, `${action} ${pressed ? 'down' : 'up'} (touch)`);
      this.recompute();
    }
  }

  private setActiveDevice(device: InputDeviceType): void {
    if (this.activeDevice !== device) {
      this.activeDevice = device;
      EventBus.emit('input:device', { device }, `Active input device: ${device}`);
    }
  }

  private handleKeyDown = (e: KeyboardEvent): void => {
    const target = e.target as HTMLElement | null;
    if (target && (target.tagName === 'INPUT' || target.tagName === 'TEXTAREA' || target.tagName === 'SELECT')) {
      return;
    }
    if (!this.pressedKeys.has(e.code)) {
      this.pressedKeys.add(e.code);
      this.setActiveDevice('keyboard');
      const action = KEY_BINDINGS[e.code];
      if (action) {
        EventBus.emit('input:action', { action, pressed: true, source: 'keyboard' }, `${action} down (${e.code})`);
      }
      this.recompute();
    }
  };

  private handleKeyUp = (e: KeyboardEvent): void => {
    if (this.pressedKeys.has(e.code)) {
      this.pressedKeys.delete(e.code);
      const action = KEY_BINDINGS[e.code];
      if (action) {
        EventBus.emit('input:action', { action, pressed: false, source: 'keyboard' }, `${action} up (${e.code})`);
      }
      this.recompute();
    }
  };

  private handleBlur = (): void => {
    this.pressedKeys.clear();
    this.virtualMove = { x: 0, y: 0 };
    this.virtualLook = { x: 0, y: 0 };
    this.virtualActions = { ...EMPTY_ACTIONS };
    this.recompute();
  };

  private handleGamepadConnected = (e: GamepadEvent): void => {
    this.gamepadName = e.gamepad.id;
    this.setActiveDevice('gamepad');
    this.recompute();
  };

  private handleGamepadDisconnected = (): void => {
    this.gamepadName = null;
    this.setActiveDevice('keyboard');
    this.recompute();
  };

  private poll = (): void => {
    if (!this.started) return;
    this.recompute();
    this.rafId = requestAnimationFrame(this.poll);
  };

  private recompute(): void {
    let mx = (this.pressedKeys.has('KeyD') || this.pressedKeys.has('ArrowRight') ? 1 : 0) -
      (this.pressedKeys.has('KeyA') || this.pressedKeys.has('ArrowLeft') ? 1 : 0);
    let my = (this.pressedKeys.has('KeyW') || this.pressedKeys.has('ArrowUp') ? 1 : 0) -
      (this.pressedKeys.has('KeyS') || this.pressedKeys.has('ArrowDown') ? 1 : 0);

    mx += this.virtualMove.x;
    my += this.virtualMove.y;

    let lx = this.virtualLook.x;
    let ly = this.virtualLook.y;

    const actions: Record<InputActionName, boolean> = {
      fire: this.virtualActions.fire || this.pressedKeys.has('KeyE'),
      aim: this.virtualActions.aim || this.pressedKeys.has('KeyQ'),
      jump: this.virtualActions.jump || this.pressedKeys.has('Space'),
      crouch: this.virtualActions.crouch || this.pressedKeys.has('KeyC') || this.pressedKeys.has('ControlLeft'),
      sprint: this.virtualActions.sprint || this.pressedKeys.has('ShiftLeft'),
      reload: this.virtualActions.reload || this.pressedKeys.has('KeyR'),
      pause: this.virtualActions.pause || this.pressedKeys.has('Escape'),
    };

    const pads = typeof navigator.getGamepads === 'function' ? navigator.getGamepads() : [];
    const pad = Array.from(pads).find((p): p is Gamepad => p !== null);
    if (pad) {
      const gx = applyDeadzone(pad.axes[0] ?? 0);
      const gy = applyDeadzone(-(pad.axes[1] ?? 0));
      const rx = applyDeadzone(pad.axes[2] ?? 0);
      const ry = applyDeadzone(-(pad.axes[3] ?? 0));
      if (gx !== 0 || gy !== 0 || rx !== 0 || ry !== 0) {
        this.setActiveDevice('gamepad');
      }
      mx += gx;
      my += gy;
      lx += rx;
      ly += ry;
      if (pad.buttons[7]?.pressed) actions.fire = true;
      if (pad.buttons[6]?.pressed) actions.aim = true;
      if (pad.buttons[0]?.pressed) actions.jump = true;
      if (pad.buttons[1]?.pressed) actions.crouch = true;
      if (pad.buttons[10]?.pressed) actions.sprint = true;
      if (pad.buttons[2]?.pressed) actions.reload = true;
      if (pad.buttons[9]?.pressed) actions.pause = true;
      this.gamepadName = pad.id;
    }

    const mLen = Math.hypot(mx, my);
    if (mLen > 1) {
      mx /= mLen;
      my /= mLen;
    }
    const lLen = Math.hypot(lx, ly);
    if (lLen > 1) {
      lx /= lLen;
      ly /= lLen;
    }

    const hash = [
      this.activeDevice,
      mx.toFixed(2),
      my.toFixed(2),
      lx.toFixed(2),
      ly.toFixed(2),
      actions.fire ? 1 : 0,
      actions.aim ? 1 : 0,
      actions.jump ? 1 : 0,
      actions.crouch ? 1 : 0,
      actions.sprint ? 1 : 0,
      actions.reload ? 1 : 0,
      actions.pause ? 1 : 0,
      this.gamepadName ?? '',
    ].join('|');

    if (hash === this.lastEmitHash) return;
    this.lastEmitHash = hash;

    this.snapshot = {
      activeDevice: this.activeDevice,
      move: { x: mx, y: my },
      look: { x: lx, y: ly },
      actions,
      gamepadName: this.gamepadName,
    };

    this.listeners.forEach((fn) => fn(this.snapshot));
  }
}

export const InputRouter = new InputRouterSingleton();
