import { describe, expect, it } from 'vitest';
import { CoopBot } from '../bots/ch2';
import { noInput, type PlayerInput } from '../../src/core/types';
import { L, make, put, run, keys } from './helpers';
import type { Ch2Sim, Snapshot } from '../../src/chapters/ch2';

const ZONES = L.zones.map((z, i) => [i, z.id] as const);
/** 可重复的随机数，只给测试用 */
const rng = (seed: number) => () => { seed = (seed * 1664525 + 1013904223) >>> 0; return seed / 2 ** 32; };
/** 像小孩乱按：每个键随机按住一小段时间，偏爱某个方向 */
function masher(seed: number): () => PlayerInput {
  const r = rng(seed), left: Record<string, number> = {}, on: Record<string, boolean> = {};
  const lean = r() < 0.75 ? 0.75 : 0.3;
  return () => {
    const i = noInput();
    for (const k of Object.keys(i) as (keyof PlayerInput)[]) {
      if ((left[k] = (left[k] ?? 0) - 1) <= 0) {
        left[k] = 5 + Math.floor(r() * 80);
        on[k] = r() < (k === 'right' ? lean : k === 'left' ? 1 - lean : k === 'down' ? 0.35 : 0.5);
      }
      i[k] = on[k];
    }
    return i;
  };
}
const passed = (s: Ch2Sim, z: number) => s.zone > z || s.phase === 'won';
/** every：每几步看一次画面；late：看到的是几步以前的画面 */
function coop(s: Ch2Sim, z: number, seconds: number, every = 1, late = 0): number {
  const bot = new CoopBot(), seen: Snapshot[] = [];
  let i = 0, keys: [PlayerInput, PlayerInput] = [noInput(), noInput()];
  for (; i < 60 * seconds && !passed(s, z); i++) {
    seen.push(structuredClone(s.snapshot()));
    if (seen.length > late + 1) seen.shift();
    if (i % every === 0) keys = bot.next(seen[0]);
    s.step(keys);
  }
  return i / 60;
}

describe('两人合作能过', () => {
  it.each(ZONES)('第 %i 关 %s', (z) => {
    const s = make(z);
    const seconds = coop(s, z, 120), st = s.stats[z];
    console.log(`第 ${z} 关：${seconds.toFixed(1)} 秒，被兜 ${st.catches} 次，重来 ${st.restarts} 次，最长没按键 阿秀 ${st.longestIdle[0].toFixed(1)} 秒、细妹 ${st.longestIdle[1].toFixed(1)} 秒`);
    expect(passed(s, z)).toBe(true);
    expect(Math.max(...st.longestIdle)).toBeLessThanOrEqual(8);
  });
  it.each([[3, 3], [6, 6], [8, 10]])('反应慢也能过：每 %i 步看一眼，再晚 %i 步', (every, late) => {
    for (const [z] of ZONES) { const s = make(z); coop(s, z, 120, every, late); expect(passed(s, z), `第 ${z} 关`).toBe(true); }
  });
  it('从头到尾一口气通关', () => {
    const s = make(0), bot = new CoopBot();
    for (let i = 0; i < 60 * 300 && s.phase !== 'won'; i++) s.step(bot.next(s.snapshot()));
    expect(s.phase).toBe('won');
  });
});

describe('只操作一个人过不去', () => {
  for (const who of [0, 1] as const) {
    const name = who === 0 ? '只有阿秀' : '只有细妹';
    it.each(ZONES)(`${name}，第 %i 关 %s：乱按`, (z) => {
      for (let seed = 1; seed <= 30; seed++) {
        const s = make(z), m = masher(seed * 97 + z);
        for (let i = 0; i < 60 * 60; i++) {
          const a: [PlayerInput, PlayerInput] = [noInput(), noInput()];
          a[who] = m();
          s.step(a);
          if (passed(s, z)) throw new Error(`种子 ${seed} 一个人过了，用了 ${(i / 60).toFixed(1)} 秒`);
        }
      }
    });
    it.each(ZONES)(`${name}，第 %i 关 %s：照攻略打，同伴不动`, (z) => {
      const s = make(z), bot = new CoopBot();
      for (let i = 0; i < 60 * 90; i++) {
        const a = bot.next(s.snapshot());
        a[who === 0 ? 1 : 0] = noInput();
        s.step(a);
      }
      expect(passed(s, z)).toBe(false);
    });
  }
  it('把同伴提前放到最有利的位置，一个人也泼不中熊的脸', () => {
    for (let seed = 1; seed <= 20; seed++) {
      const s = make(3), m = masher(seed);
      put(s, 1, 7200); s.players[1].sooted = true;
      for (let i = 0; i < 60 * 40; i++) s.step([m(), keys('down')]);
      expect(s.hits).toBe(0);
    }
  });
});

describe('没有卡死的位置', () => {
  it.each(ZONES)('第 %i 关 %s：乱玩之后，两人合作仍能通关', (z) => {
    const slow: string[] = [];
    for (let seed = 1; seed <= +(import.meta.env.VITE_SEEDS ?? 40); seed++) {
      const s = make(z), a = masher(seed * 31), b = masher(seed * 57 + 5);
      for (let i = 0; i < 60 * 25 && !passed(s, z); i++) s.step([a(), b()]);
      if (passed(s, z)) continue;
      run(s, 0.2);
      const before = JSON.stringify(s.snapshot().players.map((p) => [Math.round(p.x), Math.round(p.y)])) + s.pushables.map((o) => Math.round(o.x));
      coop(s, z, 150);
      if (!passed(s, z)) slow.push(`种子 ${seed} 起点 ${before} 停在 ${JSON.stringify(s.snapshot().players.map((p) => [Math.round(p.x), Math.round(p.y), p.sooted, p.water]))} 箱 ${s.pushables.map((o) => Math.round(o.x))} 熊 ${s.bear?.task.k} ${Math.round(s.bear?.x ?? 0)} 重来 ${s.stats[z].restarts}`);
    }
    expect(slow).toEqual([]);
  });
});
