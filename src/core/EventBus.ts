export interface LogEntry {
  id: number;
  timestamp: string;
  channel: string;
  detail: string;
}

type Listener<T = unknown> = (payload: T) => void;

export interface BlackoutEventMap {
  'boot:ready': { rendererProfile: string; isSoftwareGl: boolean };
  'settings:changed': { key: string; value: string | number | boolean };
  'settings:reset': { profile: string };
  'input:device': { device: 'keyboard' | 'touch' | 'gamepad' };
  'input:action': { action: string; pressed: boolean; source: string };
  'camera:preset': { preset: string };
  'lighting:changed': { mode: string };
  'checklist:toggled': { id: string; done: boolean };
  'audio:ping': { frequency: number };
}

class EventBusSingleton {
  private listeners = new Map<string, Set<Listener>>();
  private history: LogEntry[] = [];
  private historyListeners = new Set<(entries: LogEntry[]) => void>();
  private nextId = 1;
  private readonly maxHistory = 40;

  on<K extends keyof BlackoutEventMap>(
    channel: K,
    listener: Listener<BlackoutEventMap[K]>,
  ): () => void {
    let set = this.listeners.get(channel);
    if (!set) {
      set = new Set();
      this.listeners.set(channel, set);
    }
    const wrapped = listener as Listener;
    set.add(wrapped);
    return () => {
      set?.delete(wrapped);
    };
  }

  emit<K extends keyof BlackoutEventMap>(
    channel: K,
    payload: BlackoutEventMap[K],
    detail?: string,
  ): void {
    const set = this.listeners.get(channel);
    if (set) {
      set.forEach((fn) => fn(payload));
    }

    const now = new Date();
    const timestamp = now.toTimeString().slice(0, 8);
    const entry: LogEntry = {
      id: this.nextId++,
      timestamp,
      channel,
      detail: detail ?? JSON.stringify(payload),
    };

    this.history = [entry, ...this.history].slice(0, this.maxHistory);
    this.historyListeners.forEach((fn) => fn(this.history));
  }

  getHistory(): LogEntry[] {
    return this.history;
  }

  subscribeHistory(listener: (entries: LogEntry[]) => void): () => void {
    this.historyListeners.add(listener);
    listener(this.history);
    return () => {
      this.historyListeners.delete(listener);
    };
  }

  clearHistory(): void {
    this.history = [];
    this.historyListeners.forEach((fn) => fn(this.history));
  }
}

export const EventBus = new EventBusSingleton();
