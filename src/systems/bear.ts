import type { BearSpec, Rect, Tuning } from '../core/types';
import { STEP } from '../core/clock';
import { segmentHits } from './physics';

export type Mood = 'calm' | 'suspicious' | 'search' | 'chase';
export type Task =
  | { k: 'post' }
  | { k: 'go'; x: number; wait: number; why: 'meow' | 'noise' | 'seen' | 'peek' }
  | { k: 'listen'; x: number; left: number }
  | { k: 'relight' }
  | { k: 'chase'; who: 0 | 1; unseen: number; lastX: number; stuck: number }
  | { k: 'retreat' }
  | { k: 'gloat'; left: number }
  | { k: 'wipe'; left: number }
  | { k: 'leave' }
  | { k: 'gone' };

export interface Bear {
  x: number; px: number; facing: -1 | 1; task: Task;
  suspicion: number; patrolTo: 0 | 1;
  sight?: number;
  /** 刚听过猫叫，这么多秒内不再理会 */ meowDeaf: number;
  /** 最近一次看到动静的位置和人 */ clueX: number; clueWho: 0 | 1;
}

/** 熊眼里的一个目标：人，或者会自己动的东西 */
export interface Target {
  who: 0 | 1; x: number; feet: number; h: number;
  /** 抹了灰、在黑影里、又没有快速移动 */ sootHidden: boolean;
  lit: boolean; ignore: boolean;
}
export interface Cover { x: number; w: number; h: number; reach: number }
export interface Senses {
  targets: Target[]; solids: Rect[]; covers: Cover[];
  /** 看得见的“会自己动的东西”：抹了灰的和没抹灰的 */ sootedMover?: number; plainMover?: number;
  floorY: number;
}

export const makeBear = (s: BearSpec): Bear =>
  ({ x: s.post, px: s.post, facing: s.facing, task: { k: 'post' }, suspicion: 0, patrolTo: 0, clueX: s.post, clueWho: 0, sight: s.sight, meowDeaf: 0 });

export const moodOf = (b: Bear, t: Tuning['bear']): Mood =>
  b.task.k === 'chase' ? 'chase' : b.suspicion >= t.searchAt ? 'search' : b.suspicion >= t.suspiciousAt ? 'suspicious' : 'calm';

/** 袖子放下来，泼水才有用 */
export const sleeveDown = (b: Bear): boolean => b.task.k === 'listen';
const blind = (b: Bear) => b.task.k === 'retreat' || b.task.k === 'gloat' || b.task.k === 'leave' || b.task.k === 'gone' || b.task.k === 'wipe';

/** 熊看这个目标的清楚程度，单位是“每秒涨多少警觉”。0 表示看不见。 */
export const sightOf = (b: Bear, t: Tuning['bear']) => b.sight ?? t.sightDark;
export function noticeRate(b: Bear, m: Target, s: Senses, t: Tuning['bear']): number {
  if (blind(b) || m.ignore || m.sootHidden) return 0;
  const dx = m.x - b.x, dist = Math.abs(dx);
  if (Math.sign(dx) !== b.facing && dist > 1) return 0;
  if (!m.lit && dist > sightOf(b, t)) return 0;
  for (const c of s.covers) {
    const between = (c.x - b.x) * b.facing > 0 && (m.x - c.x) * b.facing > 0;
    if (between && Math.abs(m.x - c.x) < c.reach && m.h < c.h && m.feet > s.floorY - 1) return 0;
  }
  const ex = b.x + b.facing * 40, ey = s.floorY - t.height + 30;
  const clear = (y: number) => !s.solids.some((r) => segmentHits(ex, ey, m.x, y, r));
  if (!clear(m.feet - m.h + 12) && !clear(m.feet - m.h / 2)) return 0;
  const base = (m.lit ? t.seeLit : t.seeDark) * (1 - 0.5 * Math.min(1, dist / 1200));
  if (b.task.k === 'listen') return base * t.listenFactor; // 抬着头听，顾不上看
  return dist < t.closeReach ? base * t.closeFactor : base; // 到了跟前，一眼就认出来
}

const canSeeX = (b: Bear, x: number, t: Tuning['bear']) =>
  !blind(b) && Math.sign(x - b.x) === b.facing && Math.abs(x - b.x) < sightOf(b, t);

export interface BearEvents { say(key: string): void; caught(who: 0 | 1): void; relit(): void }
export interface BearWorld { spec: BearSpec; fireSpot?: number; fireLeft: number; fireOut: boolean; chaseMin: number }

export function stepBear(b: Bear, s: Senses, w: BearWorld, t: Tuning['bear'], ev: BearEvents): void {
  b.px = b.x;
  if (b.task.k === 'gone') return;
  const clamp = (x: number, [lo, hi]: [number, number]) => Math.max(lo, Math.min(hi, x));
  const walk = (x: number, speed: number, face = true): boolean => {
    const d = x - b.x, step = speed * STEP;
    if (Math.abs(d) <= step) { b.x = x; return true; }
    if (face) b.facing = Math.sign(d) as -1 | 1;
    b.x += Math.sign(d) * step;
    return false;
  };

  // ---- 看
  let best = 0, seen: Target | undefined;
  for (const m of s.targets) {
    const r = noticeRate(b, m, s, t);
    if (r > best) { best = r; seen = m; }
  }
  b.meowDeaf = Math.max(0, b.meowDeaf - STEP);
  const before = b.suspicion;
  const barrel = s.sootedMover !== undefined && canSeeX(b, s.sootedMover, t) ? s.sootedMover : undefined;
  if (seen) { b.suspicion += best * STEP; b.clueX = seen.x; b.clueWho = seen.who; }
  else if (b.task.k !== 'chase' && ((s.plainMover !== undefined && canSeeX(b, s.plainMover, t)) || (barrel !== undefined && Math.abs(barrel - b.x) < t.closeReach))) {
    // 没抹灰的木桶自己走路，或者走到了鼻子跟前，一眼就露馅
    b.suspicion = 100; b.clueX = barrel ?? s.plainMover!; b.clueWho = 0; ev.say('barrelWalks');
  } else if (barrel !== undefined) {
    b.suspicion = Math.min(99, b.suspicion + t.seeMovingObject * STEP); b.clueX = barrel; b.clueWho = 0;
  } else if (b.task.k !== 'chase') b.suspicion = Math.max(0, b.suspicion - t.calmDown * STEP);
  b.suspicion = Math.min(100, b.suspicion);

  if (b.suspicion >= 100 && b.task.k !== 'chase' && !blind(b)) {
    b.task = { k: 'chase', who: b.clueWho, unseen: 0, lastX: b.clueX, stuck: 0 };
    ev.say('chase');
  } else if (!w.spec.stayPut && b.suspicion >= t.searchAt && before < t.searchAt && (b.task.k === 'post' || b.task.k === 'go')) {
    b.task = { k: 'go', x: clamp(b.clueX, w.spec.bounds), wait: t.sniffSeconds, why: 'seen' };
    ev.say('search');
  } else if (b.suspicion >= t.suspiciousAt && before < t.suspiciousAt) ev.say('suspicious');

  if (w.fireOut && w.fireSpot !== undefined && (b.task.k === 'post' || b.task.k === 'go' || b.task.k === 'listen')) {
    b.task = { k: 'relight' };
    ev.say('fireOut');
  }

  // ---- 做
  const task = b.task;
  switch (task.k) {
    case 'post': {
      if (b.suspicion >= t.suspiciousAt) break; // 起疑时站住不动，盯着看
      const { patrol, post, facing } = w.spec;
      if (patrol) { if (walk(patrol[b.patrolTo], t.walkSpeed * 0.7)) b.patrolTo = b.patrolTo ? 0 : 1; }
      else { b.facing = facing; walk(post, t.walkSpeed, false); b.facing = facing; } // 倒退着走回去，眼睛不离开
      break;
    }
    case 'go':
      if (walk(task.x, t.walkSpeed)) {
        if (task.why === 'peek') b.facing = -1;
        for (const m of s.targets) if ((task.why === 'meow' || task.why === 'seen') && !m.ignore && Math.abs(m.x - b.x) < t.sniffRadius) {
          b.suspicion = Math.min(100, b.suspicion + (t.sniffRate + t.calmDown) * STEP); b.clueX = m.x; b.clueWho = m.who;
        }
        task.wait -= STEP;
        if (task.wait <= 0) b.task = { k: 'post' };
      }
      break;
    case 'listen':
      if (Math.abs(task.x - b.x) > 5) b.facing = Math.sign(task.x - b.x) as -1 | 1;
      task.left -= STEP;
      if (task.left <= 0) b.meowDeaf = t.ignoreMeowSeconds;
      if (task.left <= 0) b.task = w.spec.stayPut || w.spec.listen ? { k: 'post' } : { k: 'go', x: clamp(task.x, w.spec.bounds), wait: t.sniffSeconds, why: 'meow' };
      break;
    case 'relight':
      if (walk(w.fireSpot!, t.relightWalkSpeed)) {
        b.facing = -1;
        if (w.fireLeft <= 0) { ev.relit(); ev.say('fireBack'); b.task = { k: 'post' }; }
      }
      break;
    case 'chase': {
      const m = s.targets.find((q) => q.who === task.who)!;
      if (m.ignore) { b.task = { k: 'post' }; b.suspicion = 0; break; }
      const visible = noticeRate(b, m, s, t) > 0;
      if (visible) { task.unseen = 0; task.lastX = m.x; } else task.unseen += STEP;
      const lo = Math.max(w.spec.chase[0], w.chaseMin);
      const to = clamp(task.lastX, [lo, w.spec.chase[1]]);
      // 够不着又看得见时不会一直僵着，过一会儿就放弃
      if (walk(to, t.chaseSpeed) && to !== task.lastX) task.stuck += STEP; else task.stuck = 0;
      if (Math.abs(m.x - b.x) < t.catchReach && s.floorY - m.feet < t.height) {
        ev.caught(m.who); ev.say('caught');
        b.suspicion = 0; b.facing = -b.facing as -1 | 1;
        b.task = { k: 'gloat', left: t.gloatSeconds };
      } else if (task.stuck > t.standoffSeconds) {
        b.suspicion = 0; b.task = { k: 'retreat' }; ev.say('giveUp');
      } else if (task.unseen > t.loseSeconds) {
        b.suspicion = t.suspiciousAt; b.task = { k: 'post' }; ev.say('lost');
      }
      break;
    }
    case 'retreat':
      if (walk(w.spec.post, t.walkSpeed * 1.5)) { b.facing = w.spec.facing; b.task = { k: 'post' }; }
      break;
    case 'gloat': {
      const away = b.x + b.facing * 400;
      walk(clamp(away, w.spec.bounds), t.walkSpeed);
      task.left -= STEP;
      if (task.left <= 0) b.task = { k: 'post' };
      break;
    }
    case 'wipe':
      task.left -= STEP;
      if (task.left <= 0) b.task = { k: 'go', x: w.spec.bounds[0], wait: t.peekSeconds, why: 'peek' };
      break;
    case 'leave':
      b.facing = 1; b.x += t.walkSpeed * 1.8 * STEP;
      if (b.x > w.spec.chase[1]) b.task = { k: 'gone' };
      break;
  }
}

/** 听见响动。猫叫：先抬头听，再走过去闻。泼水声：直接走过去看。 */
export function hear(b: Bear, x: number, kind: 'meow' | 'noise', spec: BearSpec, t: Tuning): 'listen' | 'go' | null {
  if (blind(b) || b.task.k === 'chase' || b.task.k === 'relight' || b.task.k === 'listen') return null;
  const at = Math.max(spec.bounds[0], Math.min(spec.bounds[1], x));
  if (kind === 'meow') {
    if (b.meowDeaf > 0) return null;
    if (b.task.k === 'post') { b.task = { k: 'listen', x, left: spec.listen ?? t.bear.listenSeconds }; return 'listen'; }
    if (b.task.k === 'go' && b.task.why !== 'peek') { b.task = { k: 'go', x: at, wait: t.bear.sniffSeconds, why: 'meow' }; return 'go'; }
    return null;
  }
  if (spec.stayPut || (b.task.k === 'go' && b.task.why === 'peek')) return null;
  b.task = { k: 'go', x: at, wait: t.water.noiseSeconds, why: 'noise' };
  return 'go';
}
