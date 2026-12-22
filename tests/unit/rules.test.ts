import { describe, expect, it } from 'vitest';
import { FixedClock } from '../../src/core/clock';
import { SPLIT_AT, splitView } from '../../src/systems/camera';
import { keys, make, put, run, says } from './helpers';

describe('移动与碰撞', () => {
  it('细妹跳得上 250 高的台子，阿秀跳不上', () => {
    const s = make(0);
    let top = [900, 900];
    for (let i = 0; i < 60; i++) { s.step([keys('up'), keys('up')]); top = top.map((t, k) => Math.min(t, s.players[k].y)); }
    expect(900 - top[1]).toBeGreaterThanOrEqual(250);
    expect(900 - top[0]).toBeLessThan(180);
  });
  it('轻点跳键跳得低', () => {
    const s = make(0); let top = 900;
    for (let i = 0; i < 60; i++) { s.step([keys(), i < 4 ? keys('up') : keys()]); top = Math.min(top, s.players[1].y); }
    expect(900 - top).toBeLessThan(160);
  });
  it('90 高的洞：细妹蹲下能过，站着过不去；阿秀蹲下也过不去', () => {
    const s = make(1);
    put(s, 0, 1950); put(s, 1, 2060);
    run(s, 2, keys('right', 'down'), keys('right'));
    expect(s.players[1].x).toBeLessThan(2120);
    run(s, 3, keys('right', 'down'), keys('right', 'down'));
    expect(s.players[1].x).toBeGreaterThan(2160);
    expect(s.players[0].x).toBeLessThan(2120);
  });
  it('蹲在洞里松开蹲键，不会站起来卡进墙里', () => {
    const s = make(1); put(s, 1, 2050);
    run(s, 0.6, keys(), keys('right', 'down'));
    run(s, 0.5);
    expect(s.players[1].x).toBeGreaterThan(2100);
    expect(s.players[1].h).toBe(80);
  });
  it('阿秀能推能拉箱子，细妹推不动', () => {
    const s = make(0), box = s.pushables[0];
    put(s, 1, 700); run(s, 1, keys(), keys('left')); expect(box.x).toBe(520);
    put(s, 1, 200); put(s, 0, 400); run(s, 1, keys('right')); expect(box.x).toBeGreaterThan(600);
    const at = box.x; run(s, 0.6, keys('left', 'act')); expect(box.x).toBeLessThan(at - 80);
  });
  it('箱子推到墙角还能拉出来', () => {
    const s = make(0), box = s.pushables[0];
    box.x = box.px = 60; put(s, 0, 160); put(s, 1, 700);
    run(s, 1, keys('right', 'act')); expect(box.x).toBeGreaterThan(200);
  });
  it('箱子不会把同伴挤进墙里', () => {
    const s = make(0), box = s.pushables[0];
    box.x = box.px = 1350; put(s, 0, 1250); put(s, 1, 1445);
    run(s, 2, keys('right'));
    const m = s.players[1];
    expect(m.x + 28).toBeLessThanOrEqual(1500.01);
    expect(m.x - 28).toBeGreaterThanOrEqual(box.x + 60 - 0.01);
  });
});

describe('熊', () => {
  const lookAt = (setup: (s: ReturnType<typeof make>) => void, seconds = 0.5, mei = keys()) => {
    const s = make(2); put(s, 0, 3600); setup(s); run(s, seconds, keys(), mei); return s;
  };
  it('没抹灰会被看见，抹灰蹲走看不见，抹灰站着跑会被看见', () => {
    expect(lookAt((s) => put(s, 1, 4700)).bear!.suspicion).toBeGreaterThan(40);
    expect(lookAt((s) => { put(s, 1, 4700); s.players[1].sooted = true; }, 0.5, keys('down', 'left')).bear!.suspicion).toBe(0);
    expect(lookAt((s) => { put(s, 1, 4700); s.players[1].sooted = true; }, 0.5, keys('left')).bear!.suspicion).toBeGreaterThan(20);
  });
  it('有光的地方，抹了灰也会被看见', () => {
    const s = make(1); put(s, 1, 2700); s.players[1].sooted = true;
    run(s, 0.2, keys(), keys('down'));
    expect(s.bear!.suspicion).toBeGreaterThan(20);
  });
  it('背后的人看不见', () => { expect(lookAt((s) => put(s, 1, 5300)).bear!.suspicion).toBe(0); });
  it('阿秀蹲在木桶后面看不见，站起来就露馅', () => {
    const at = (s: ReturnType<typeof make>) => { s.pushables[0].x = 4700; put(s, 0, 4605); put(s, 1, 3600); };
    const a = make(2); at(a); run(a, 0.5, keys('down')); run(a, 0.1, keys('down')); expect(a.bear!.suspicion).toBeLessThan(15);
    const b = make(2); at(b); run(b, 0.5); expect(b.bear!.suspicion).toBeGreaterThan(30);
  });
  it('没抹灰的木桶自己走路，立刻追', () => {
    const s = make(2); s.pushables[0].x = 4500; put(s, 0, 4405);
    run(s, 0.6, keys('right', 'down')); expect(says(s)).toContain('barrelWalks');
  });
  it('躲开视线后会放弃追赶', () => {
    const s = make(3); put(s, 0, 5650); put(s, 1, 6500); s.players[1].sooted = true; // 抹了灰蹲在黑影里
    s.bear!.task = { k: 'chase', who: 1, unseen: 0, lastX: 7000, stuck: 0 };
    run(s, 1.4, keys(), keys('down')); expect(s.bear!.task.k).toBe('chase');
    run(s, 0.3, keys(), keys('down')); expect(s.bear!.task.k).toBe('post'); expect(says(s)).toContain('lost');
  });
  it('隔着水够不着人，对峙一会儿就放弃', () => {
    const s = make(2); put(s, 0, 4100); put(s, 1, 3700);
    s.bear!.suspicion = 100; s.bear!.x = 4600;
    run(s, 5); expect(says(s)).toContain('giveUp');
  });
  it('猫叫：转头听 2.6 秒，再走过去；这一关的熊只听 2 秒，之后 3 秒不理', () => {
    const s = make(3); put(s, 0, 5700); put(s, 1, 7300); s.players[1].sooted = true;
    s.step([keys(), keys('act')]);
    expect(s.bear!.task.k).toBe('listen');
    run(s, 2.5); expect(s.bear!.task.k).toBe('listen');
    run(s, 0.3); expect(s.bear!.task.k).toBe('go');
    const t = make(2); put(t, 0, 3600); put(t, 1, 5445); t.players[1].sooted = true;
    t.step([keys(), keys('act')]); run(t, 1.9); expect(t.bear!.facing).toBe(1);
    run(t, 0.3); expect(t.bear!.facing).toBe(-1);
    run(t, 1); t.step([keys(), keys('act')]); expect(t.bear!.task.k).toBe('post');
  });
});

describe('水、灰、火', () => {
  it('泼水灭火，6 秒后熊才重新点着；期间再泼会重新计时', () => {
    const s = make(1); put(s, 0, 1970); put(s, 1, 1650);
    const throwOne = () => { s.players[0].water = true; s.players[0].facing = 1; run(s, 0.42, keys('ability')); run(s, 1.25); };
    throwOne(); expect(s.fireOn).toBe(false);
    run(s, 4); expect(s.fireOn).toBe(false);
    const before = s.fireLeft; throwOne(); expect(s.fireLeft).toBeGreaterThan(before);
    run(s, 6.5); expect(s.fireOn).toBe(true);
  });
  it('水和灰相反：泼到细妹，身上和手里的灰都没了', () => {
    const s = make(1); put(s, 1, 1720);
    run(s, 0.05, keys(), keys('ability'));
    expect([s.players[1].sooted, s.players[1].ash]).toEqual([true, 1]);
    put(s, 1, 2540); put(s, 0, 1970); s.players[0].water = true;
    run(s, 0.42, keys('ability'), keys('down')); run(s, 1.2, keys(), keys('down'));
    expect([s.players[1].sooted, s.players[1].ash]).toEqual([false, 0]);
  });
  it('竹槽漏水会洗灰；阿秀举着时不会；她一松手又漏', () => {
    const s = make(2); put(s, 0, 4070); put(s, 1, 4300); s.players[1].sooted = true;
    run(s, 1, keys('act'), keys('down')); expect(s.players[1].sooted).toBe(true);
    run(s, 0.05, keys(), keys('down')); expect(s.players[1].sooted).toBe(false);
  });
  it('熊抬头听时泼中才算数，平时用袖子挡住', () => {
    const s = make(3); put(s, 1, 7300); s.players[1].sooted = true;
    const drop = () => { s.drops.push({ x: s.bear!.x, y: 500, px: 0, py: 0, vx: 0, vy: 0 }); };
    drop(); run(s, 1); expect(s.hits).toBe(0); expect(says(s)).toContain('blocked');
    const t = make(3); put(t, 1, 7300); t.players[1].sooted = true;
    t.step([keys(), keys('act')]); t.drops.push({ x: t.bear!.x, y: 500, px: 0, py: 0, vx: 0, vy: 0 }); run(t, 1);
    expect(t.hits).toBe(1);
  });
});

describe('失败与救人', () => {
  const caught = (who: 0 | 1) => { const s = make(2); put(s, 0, 4700); put(s, 1, 4700); const p = s.players[who]; p.bundled = true; p.bundleLeft = 6; s.bear!.task = { k: 'gloat', left: 99 }; return s; };
  it('同伴按住 1 秒解开', () => {
    const s = caught(1); run(s, 0.9, keys('act')); expect(s.players[1].bundled).toBe(true);
    run(s, 0.2, keys('act')); expect(s.players[1].bundled).toBe(false); expect(s.stats[2].rescues).toBe(1);
  });
  it('中途松手要重新来', () => { const s = caught(0); run(s, 0.8, keys(), keys('act')); run(s, 0.1); run(s, 0.5, keys(), keys('act')); expect(s.players[0].bundled).toBe(true); });
  it('6 秒没救就重来，从失败到能操作不超过 2 秒', () => {
    const s = caught(1); put(s, 0, 3700);
    run(s, 5.9); expect(s.phase).toBe('play');
    run(s, 0.2); expect(s.phase).toBe('failed');
    run(s, 1.3); expect(s.phase).toBe('play'); expect(s.players[1].bundled).toBe(false);
  });
  it('两人都被兜住，立刻重来', () => { const s = caught(1); s.players[0].bundled = true; s.players[0].bundleLeft = 6; run(s, 0.05); expect(s.phase).toBe('failed'); });
  it('重来时两人都在，门关着，机关复位', () => {
    const s = make(2); s.plugged = true; s.pushables[0].x = 5000; s.restart();
    expect(s.plugged).toBe(false); expect(s.pushables[0].x).toBe(3880); expect(s.players.map((p) => p.x)).toEqual([3620, 3700]);
  });
});

describe('门', () => {
  it('两人都到门口才开；一个人到不开', () => {
    const s = make(1); s.solved = true; s.bear!.task = { k: 'gone' }; put(s, 0, 3400); put(s, 1, 2800);
    run(s, 0.2); expect(s.gates[1]).toBe(false);
    put(s, 1, 3440); run(s, 0.1); expect(s.gates[1]).toBe(true);
  });
  it('有人还在门洞里时门不会关上夹人', () => {
    const s = make(1); s.solved = true; s.bear!.task = { k: 'gone' }; put(s, 0, 3400); put(s, 1, 3440);
    run(s, 0.1); put(s, 0, 3700); put(s, 1, 3520); run(s, 0.5);
    expect(s.zone).toBe(1); expect(s.gates[1]).toBe(true);
    put(s, 1, 3700); run(s, 0.1); expect(s.zone).toBe(2);
  });
});

describe('时钟和分屏', () => {
  it('144、60、30 帧下，每秒都是 60 步', () => {
    for (const fps of [144, 60, 30]) { const c = new FixedClock(); let n = 0; for (let i = 0; i < fps * 10; i++) n += c.advance(1000 / fps); expect(Math.abs(n - 600)).toBeLessThanOrEqual(1); }
  });
  it('卡住 5 秒后不会快进', () => { const c = new FixedClock(); expect(c.advance(5000)).toBe(8); expect(c.advance(16.7)).toBeLessThanOrEqual(2); });
  it('分开和合并时镜头不跳，两人始终在各自画面里', () => {
    let last = splitView(3000, 3000, 7400);
    for (let d = 0; d <= 3000; d += 5) {
      const v = splitView(3000, 3000 + d, 7400);
      expect(Math.abs(v.left - last.left)).toBeLessThan(6); expect(Math.abs(v.right - last.right)).toBeLessThan(6);
      expect(Math.abs(3000 - v.left)).toBeLessThanOrEqual(480); expect(Math.abs(3000 + d - v.right)).toBeLessThanOrEqual(480);
      last = v;
    }
  });
  it('两人相距不超过 1200 时是一整屏', () => {
    expect(SPLIT_AT).toBe(1200);
    expect(splitView(3000, 4190, 7400).split).toBe(0); expect(splitView(3000, 4600, 7400).split).toBe(1);
  });
  it('同样的按键永远得到同样的结果', () => {
    const play = () => { const s = make(2); for (let i = 0; i < 900; i++) s.step([keys(i % 90 < 60 ? 'right' : 'act'), keys(i % 50 < 30 ? 'right' : 'ability')]); return JSON.stringify(s.snapshot()); };
    expect(play()).toBe(play());
  });
});
