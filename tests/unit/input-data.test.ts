import { describe, expect, it } from 'vitest';
import controls from '../../public/data/controls.json';
import story from '../../public/data/story.json';
import { build, DataError } from '../../src/core/data';
import { Keys, readPad } from '../../src/core/input';
import { INPUT_KEYS, type Controls } from '../../src/core/types';
import { L, T } from './helpers';

const C = controls as unknown as Controls;
const on = (i: object) => Object.entries(i).filter((e) => e[1]).map((e) => e[0]).sort().join('+');
const both = (k: Keys) => k.read().map(on);

describe('输入', () => {
  it('两人的键互不影响，三套键位都没有重复的键', () => {
    const k = new Keys(C.schemes[0]);
    for (const c of ['KeyD', 'KeyW', 'ArrowLeft', 'KeyK']) k.down(c);
    expect(both(k)).toEqual(['right+up', 'act+left']);
    for (const s of C.schemes) expect(new Set([...INPUT_KEYS.map((x) => s.p1[x]), ...INPUT_KEYS.map((x) => s.p2[x])]).size).toBe(12);
  });
  it('窗口失去焦点后，所有键都算松开', () => {
    const k = new Keys(C.schemes[0]); k.down('KeyD'); k.down('ArrowUp'); k.releaseAll();
    expect(both(k)).toEqual(['', '']);
  });
  it('Tab 换人：原来的人保持按着的键，新的人要重新按才动', () => {
    const k = new Keys(C.schemes[0]); k.setMode(0);
    k.down('KeyF'); expect(both(k)).toEqual(['act', '']);
    k.swap(); expect(both(k)).toEqual(['act', '']);
    k.up('KeyF'); expect(both(k)).toEqual(['act', '']);
    k.down('KeyD'); k.down('KeyS'); expect(both(k)).toEqual(['act', 'down+right']);
    k.up('KeyD'); k.up('KeyS'); k.down('ArrowRight'); expect(both(k)).toEqual(['act', 'right']);
    k.up('ArrowRight'); k.swap(); expect(both(k)).toEqual(['', '']);
  });
  it('重来时，没在操作的人也停下', () => {
    const k = new Keys(C.schemes[0]); k.setMode(0); k.down('KeyD'); k.swap(); k.relax(); expect(both(k)).toEqual(['', '']);
  });
  it('一个手柄给细妹，两个各拿一个，可以对调', () => {
    const k = new Keys(C.schemes[0]);
    const pad = (i: number) => readPad({ axes: [0, 0], buttons: Array.from({ length: 16 }, (_, n) => ({ pressed: n === i })) });
    k.setPads([pad(0)]); expect(both(k)).toEqual(['', 'up']);
    k.setPads([pad(2), pad(1)]); expect(both(k)).toEqual(['act', 'ability']);
    k.padSwap = true; expect(both(k)).toEqual(['ability', 'act']);
  });
});

describe('数据文件', () => {
  const files = (over: Partial<Record<'tuning' | 'controls' | 'story' | 'level', string>> = {}) => {
    const one = (name: string, v: unknown, o?: string) => ({ name, text: o ?? JSON.stringify(v, null, 2) });
    return { tuning: one('tuning.json', T, over.tuning), controls: one('controls.json', C, over.controls), story: one('story.json', story, over.story), level: one('ch2.json', L, over.level) };
  };
  const err = (f: ReturnType<typeof files>) => { try { build(f); return ''; } catch (e) { expect(e).toBeInstanceOf(DataError); return (e as Error).message; } };
  it('正常的文件能读', () => { expect(err(files())).toBe(''); });
  it('少一个逗号：说出哪个文件、第几行', () => {
    const good = JSON.stringify(T, null, 2).split('\n'); const i = good.findIndex((l) => l.includes('"jumpHeight"')); good[i] = good[i].replace(',', '');
    expect(err(files({ tuning: good.join('\n') }))).toMatch(new RegExp(`tuning\\.json 第 ${i + 2} 行`));
  });
  it('数字写成了文字、少了一项：说出是哪一项', () => {
    const t = structuredClone(T) as any; t.bear.walkSpeed = '快'; expect(err(files({ tuning: JSON.stringify(t) }))).toContain('bear.walkSpeed');
    const u = structuredClone(T) as any; delete u.rescue.limitSeconds; expect(err(files({ tuning: JSON.stringify(u) }))).toContain('缺少“rescue.limitSeconds”');
    const s = structuredClone(story) as any; delete s.lines.meow.en; expect(err(files({ story: JSON.stringify(s) }))).toContain('lines.meow.en');
  });
});
