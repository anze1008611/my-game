import type { Controls, PlayerInput, Who } from './types';
import { INPUT_KEYS, noInput } from './types';

type Scheme = Controls['schemes'][number];
const or = (a: PlayerInput, b: PlayerInput): PlayerInput => {
  const o = noInput();
  for (const k of INPUT_KEYS) o[k] = a[k] || b[k];
  return o;
};

/**
 * 把按着的键变成两个人的操作。不碰浏览器，方便测试。
 * 单人练习时只操作一个人，另一个人保持换人那一刻按着的键。
 */
export class Keys {
  readonly held = new Set<string>();
  /** null 是两人一起玩，否则是单人练习时正在操作的人 */
  active: Who | null = null;
  padSwap = false;
  private frozen = noInput();
  private masked = new Set<string>();
  private pads: PlayerInput[] = [];

  constructor(public scheme: Scheme) {}

  down(code: string): void { this.held.add(code); }
  up(code: string): void { this.held.delete(code); this.masked.delete(code); }
  /** 窗口失去焦点时收不到“松开”，所以全部当作已松开 */
  releaseAll(): void { this.held.clear(); this.masked.clear(); this.pads = []; }
  setPads(pads: PlayerInput[]): void { this.pads = pads; }

  setMode(active: Who | null): void { this.active = active; this.frozen = noInput(); this.masked = new Set(this.held); }
  /** 按 Tab：换人，原来那个人保持现在的动作 */
  swap(): void {
    const now = this.read();
    const from: Who = this.active ?? 0;
    this.frozen = now[from];
    this.active = from === 0 ? 1 : 0;
    this.masked = new Set(this.held); // 还按着的键不算到新的人头上
  }
  /** 重来时，让没在操作的人也停下 */
  relax(): void { this.frozen = noInput(); }

  private keyboard(who: Who): PlayerInput {
    const b = who === 0 ? this.scheme.p1 : this.scheme.p2, o = noInput();
    for (const k of INPUT_KEYS) o[k] = this.held.has(b[k]) && !this.masked.has(b[k]);
    return o;
  }

  read(): [PlayerInput, PlayerInput] {
    const none = noInput();
    if (this.active === null) {
      const [first = none, second] = this.pads;
      // 一个手柄给细妹；两个手柄各拿一个；可以在菜单里对调
      let a = second ? first : none, b = second ?? first;
      if (this.padSwap) [a, b] = [b, a];
      return [or(this.keyboard(0), a), or(this.keyboard(1), b)];
    }
    const mine = this.pads.reduce(or, or(this.keyboard(0), this.keyboard(1)));
    return this.active === 0 ? [mine, { ...this.frozen }] : [{ ...this.frozen }, mine];
  }
}

export interface PadLike { axes: readonly number[]; buttons: readonly { pressed: boolean }[] }
/** 标准手柄：左摇杆或十字键移动，A 跳，X 互动，B 或 Y 用能力 */
export function readPad(p: PadLike): PlayerInput {
  const on = (i: number) => p.buttons[i]?.pressed ?? false;
  const x = p.axes[0] ?? 0, y = p.axes[1] ?? 0;
  return { left: x < -0.4 || on(14), right: x > 0.4 || on(15), up: on(0) || on(12), down: y > 0.5 || on(13), act: on(2), ability: on(1) || on(3) };
}

const NAMES: Record<string, string> = {
  ArrowLeft: '←', ArrowRight: '→', ArrowUp: '↑', ArrowDown: '↓', Period: '。(.)', Slash: '/', Comma: ',', Space: '空格',
  Numpad0: '小键盘 0', NumpadDecimal: '小键盘 .',
};
export const keyName = (code: string): string => NAMES[code] ?? code.replace(/^Key|^Digit/, '');
