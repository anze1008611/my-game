import type { Level, PlayerInput, PushableSpec, Rect, Tuning, Who, Zone } from '../core/types';
import { INPUT_KEYS, noInput } from '../core/types';
import { STEP } from '../core/clock';
import { fits, sweepX } from '../systems/physics';
import { makePlayer, movePlayer, rectOf, type Player } from '../systems/players';
import { hear, makeBear, moodOf, sleeveDown, stepBear, type Bear, type Cover, type Mood, type Senses } from '../systems/bear';

export interface Pushable extends PushableSpec { y: number; px: number; sooted: boolean; moved: number }
export interface Drop { x: number; y: number; px: number; py: number; vx: number; vy: number }
export interface Splash { x: number; y: number; age: number; hit: boolean }
export interface ZoneStats { id: string; seconds: number; catches: number; rescues: number; restarts: number; longestIdle: [number, number]; active: [number, number] }
export type SimEvent = { say: string } | { zone: number } | { phase: Phase };
export type Phase = 'play' | 'failed' | 'won';
export interface Prompt { key: 'act' | 'ability'; text: string; progress: number }

const HAND = 150; // 泼水时手的高度
const near = (a: number, b: number, d: number) => Math.abs(a - b) <= d;

/** 第 2 章“灰与水”的全部规则。不依赖画面，同样的按键永远得到同样的结果。 */
export class Ch2Sim {
  players: [Player, Player];
  zone = 0;
  phase: Phase = 'play';
  phaseLeft = 0;
  bear: Bear | null = null;
  pushables: Pushable[] = [];
  drops: Drop[] = [];
  splashes: Splash[] = [];
  gates: boolean[];
  innerOpen = false; innerLift = 0;
  solved = false;
  fireOn = false; fireLeft = 0;
  troughHeld = false; plugged = false;
  hits = 0;
  time = 0;
  stats: ZoneStats[];
  events: SimEvent[] = [];
  private idle: [number, number] = [0, 0];

  constructor(readonly level: Level, readonly t: Tuning, startZone = 0) {
    this.gates = level.zones.map((_, i) => i < startZone);
    this.stats = level.zones.map((z) => ({ id: z.id, seconds: 0, catches: 0, rescues: 0, restarts: 0, longestIdle: [0, 0], active: [0, 0] }));
    this.players = [makePlayer(0, 0, 0, t.players.xiu), makePlayer(1, 0, 0, t.players.mei)];
    this.loadZone(startZone);
    this.respawn();
  }

  get z(): Zone { return this.level.zones[this.zone]; }
  body(who: Who) { return who === 0 ? this.t.players.xiu : this.t.players.mei; }
  mood(): Mood { return this.bear ? moodOf(this.bear, this.t.bear) : 'calm'; }
  get wetActive(): boolean { return !!this.z.trough && !this.plugged && !this.troughHeld; }
  isLit(x: number): boolean { const f = this.z.fire; return !!f && this.fireOn && x > f.light[0] && x < f.light[1]; }

  /** 重置当前这一关的机关和熊 */
  loadZone(i: number): void {
    this.zone = i;
    const z = this.z;
    this.gates = this.gates.map(() => false); // 身后的门关上
    this.innerOpen = false; this.innerLift = 0; this.solved = false;
    this.fireOn = !!z.fire; this.fireLeft = 0;
    this.troughHeld = false; this.plugged = false; this.hits = 0;
    this.drops = []; this.splashes = [];
    this.bear = z.bear ? makeBear(z.bear) : null;
    this.pushables = (z.pushables ?? []).map((p) => ({ ...p, y: this.level.floorY, px: p.x, sooted: false, moved: 0 }));
    this.idle = [0, 0];
    for (const p of this.players) { p.sooted = false; p.ash = 0; p.water = false; p.charge = -1; }
    this.events.push({ zone: i });
  }

  private respawn(): void {
    for (const p of this.players) {
      const fresh = makePlayer(p.who, this.z.spawn[p.who], this.level.floorY, this.body(p.who));
      fresh.prev = p.prev;
      Object.assign(p, fresh);
    }
  }

  /** 从检查点重来（失败后自动调用，暂停菜单也能用） */
  restart(): void {
    this.stats[this.zone].restarts++;
    this.loadZone(this.zone);
    this.respawn();
    this.phase = 'play';
    this.events.push({ phase: 'play' });
  }

  solids(exceptPushable?: Pushable): Rect[] {
    const { floorY, width, solids, zones } = this.level;
    const out: Rect[] = [{ x: -200, y: floorY, w: width + 400, h: 300 }, ...solids];
    zones.forEach((z, i) => {
      if (!z.gate) return;
      out.push({ x: z.gate.x, y: -400, w: z.gate.w, h: 800 });
      if (!this.gates[i]) out.push({ x: z.gate.x, y: 400, w: z.gate.w, h: floorY - 400 });
      if (z.inner && !(i === this.zone && this.innerOpen) && i >= this.zone) out.push(z.inner);
    });
    for (const p of this.pushables) if (p !== exceptPushable) out.push(this.pushRect(p));
    return out;
  }
  pushRect(p: Pushable): Rect { return { x: p.x - p.w / 2, y: p.y - p.h, w: p.w, h: p.h }; }

  private say(key: string): void { this.events.push({ say: key }); }

  step(inputs: [PlayerInput, PlayerInput]): void {
    this.time += STEP;
    if (this.phase !== 'play') {
      for (const p of this.players) { p.px = p.x; p.py = p.y; p.prev = { ...inputs[p.who] }; }
      if (this.phase === 'failed' && (this.phaseLeft -= STEP) <= 0) this.restart();
      return;
    }
    const st = this.stats[this.zone];
    st.seconds += STEP;
    for (const p of this.pushables) { p.px = p.x; p.moved = 0; }
    this.troughHeld = false;

    for (const p of this.players) {
      const input = p.bundled ? noInput() : inputs[p.who];
      this.act(p, input);
      if (this.phase !== 'play') return;
      const busy = INPUT_KEYS.some((k) => inputs[p.who][k]);
      if (busy) st.active[p.who] += STEP;
      this.idle[p.who] = busy || p.bundled ? 0 : this.idle[p.who] + STEP;
      st.longestIdle[p.who] = Math.max(st.longestIdle[p.who], this.idle[p.who]);
      p.grace = Math.max(0, p.grace - STEP);
      p.meowCooldown = Math.max(0, p.meowCooldown - STEP);
      p.prev = { ...inputs[p.who] };
    }
    if (this.innerOpen) this.innerLift = Math.min(1, this.innerLift + STEP * 2);
    this.stepWater();
    this.stepWet();
    if (!this.fireOn) this.fireLeft = Math.max(0, this.fireLeft - STEP);
    this.updateHidden();
    this.stepBearHere();
    this.stepBundles();
    this.stepExit();
  }

  // ---------------------------------------------------------------- 玩家动作
  private act(p: Player, input: PlayerInput): void {
    const body = this.body(p.who);
    const floor = this.level.floorY;
    const pressed = input.act && !p.prev.act;
    let locked = false, forcedVx: number | undefined;

    const hold = this.holdTarget(p);
    if (input.act && hold) {
      locked = true;
      if (p.target !== hold.id) { p.target = hold.id; p.progress = 0; }
      if (hold.id === 'trough') this.troughHeld = true;
      else if ((p.progress += STEP) >= hold.seconds) { p.progress = 0; p.target = ''; this.complete(hold.id, p); }
    } else {
      p.target = ''; p.progress = 0;
      if (pressed && p.who === 0 && !p.water && p.grounded && (this.z.jars ?? []).some((x) => near(p.x, x, 80))) p.water = true;
      if (pressed && p.who === 1 && p.meowCooldown <= 0) this.meow(p);
    }

    // 泼水：按住瞄准，松开泼出
    if (p.who === 0) {
      const canAim = p.water && !p.crouch && !p.bundled;
      if (canAim && input.ability) p.charge = Math.min(1, Math.max(0, p.charge) + STEP / this.t.water.chargeSeconds);
      else if (canAim && p.charge >= 0) { this.throwWater(p); p.charge = -1; }
      else p.charge = -1;
      if (p.charge >= 0) { // 瞄准时站稳，左右键只转身
        locked = true;
        if (input.left !== input.right) p.facing = input.right ? 1 : -1;
      }
    } else if (input.ability && !p.prev.ability && !p.bundled) this.useAsh(p);

    // 推拉
    if (p.who === 0 && !p.bundled && !locked && p.grounded && !input.up) {
      const dir = (input.right ? 1 : 0) - (input.left ? 1 : 0);
      const o = this.pushables.find((q) => {
        const gap = Math.abs(q.x - p.x) - q.w / 2 - body.width / 2;
        return gap < 6 && gap > -2 && p.y > q.y - q.h + 1;
      });
      if (o && dir !== 0) {
        const side = Math.sign(o.x - p.x);
        if (dir === side || input.act) {
          const moved = this.push(p, o, dir * (p.crouch ? body.sneakSpeed : body.pushSpeed) * STEP, dir === side);
          if (moved !== 0 || dir !== side) forcedVx = moved / STEP; // 推不动时照常走，贴到箱子边上
        }
      }
      if (o && input.act) p.facing = Math.sign(o.x - p.x) as -1 | 1;
      else if (forcedVx !== undefined) p.facing = dir as -1 | 1;
    }

    movePlayer(p, input, body, this.t.players, this.solids(), { locked, forcedVx, canJump: !p.bundled });
    if (p.y > floor + 1) p.y = floor;
  }

  /** 附近需要“按住互动”的东西 */
  holdTarget(p: Player): { id: string; seconds: number } | null {
    if (p.bundled) return null;
    const z = this.z, floor = this.level.floorY;
    const mate = this.players[p.who === 0 ? 1 : 0];
    if (mate.bundled && near(p.x, mate.x, this.t.rescue.range) && Math.abs(p.y - mate.y) < 200) return { id: 'rescue', seconds: this.t.rescue.holdSeconds };
    if (p.who === 0) {
      if (z.trough && !this.plugged && p.grounded && !p.crouch && near(p.x, z.trough.handle, 45)) return { id: 'trough', seconds: 0 };
      return null;
    }
    // 被追的时候手忙脚乱，做不了细活
    if (this.bear?.task.k === 'chase' && this.bear.task.who === 1) return null;
    if (z.latch && !this.solved && near(p.x, z.latch.x, 70) && near(p.y, z.latch.y, 5)) return { id: 'latch', seconds: z.latch.hold };
    if (z.rope && !this.solved && near(p.x, z.rope.x, 60) && near(p.y, floor, 5)) return { id: 'rope', seconds: z.rope.hold };
    if (z.plug && !this.plugged && near(p.x, z.plug.x, 90) && near(p.y, floor, 145)) return { id: 'plug', seconds: z.plug.hold };
    return null;
  }

  private complete(id: string, p: Player): void {
    if (id === 'rescue') {
      const mate = this.players[p.who === 0 ? 1 : 0];
      mate.bundled = false; mate.bundleLeft = 0;
      mate.grace = p.grace = this.t.rescue.graceSeconds;
      this.stats[this.zone].rescues++;
      this.say('rescued');
    } else if (id === 'latch') this.solved = true;
    else if (id === 'plug') { this.plugged = true; this.say('plugDone'); }
    else if (id === 'rope') {
      this.solved = true; this.innerOpen = true;
      if (this.bear) { this.bear.task = { k: 'leave' }; this.bear.suspicion = 0; }
      this.say('ropeDone');
    }
  }

  private meow(p: Player): void {
    p.meowCooldown = this.t.meowCooldownSeconds;
    this.say('meow');
    if (this.bear && this.z.bear && hear(this.bear, p.x, 'meow', this.z.bear, this.t) === 'listen') this.say('listen');
  }

  /** 附近能抹灰的东西 */
  sootTarget(p: Player): Pushable | undefined {
    return this.pushables.find((q) => q.sootable && !q.sooted && Math.abs(q.x - p.x) < q.w / 2 + 90);
  }
  nearPot(p: Player): boolean { return (this.z.pots ?? []).some((x) => near(p.x, x, 80)); }

  private useAsh(p: Player): void {
    if (this.nearPot(p)) p.ash = this.t.ash.handfuls;
    if (p.ash <= 0) return;
    const o = this.sootTarget(p);
    if (o) { o.sooted = true; p.ash--; } else if (!p.sooted) { p.sooted = true; p.ash--; }
  }

  private wash(p: Player): void {
    if (p.who !== 1 || (!p.sooted && p.ash === 0)) return;
    p.sooted = false; p.ash = 0;
    this.say('washed');
  }

  /** 推拉物件，另一个人站在上面会跟着走，挡在前面会被推开 */
  private push(p: Player, o: Pushable, dx: number, pushing: boolean): number {
    const others = this.solids(o);
    const mate = this.players[p.who === 0 ? 1 : 0], mb = this.body(mate.who);
    if (!pushing) dx = sweepX(rectOf(p, this.body(p.who)), dx, others); // 拉：先看自己有没有退路
    dx = sweepX(this.pushRect(o), dx, others);
    if (dx === 0) return 0;
    const r = this.pushRect(o), mr = rectOf(mate, mb);
    const onTop = Math.abs(mate.y - r.y) < 2 && mr.x < r.x + r.w && mr.x + mr.w > r.x;
    const next = { ...r, x: r.x + dx };
    const inWay = !onTop && !fits(mr, [next]) && fits(mr, [r]);
    if (inWay) {
      const m = sweepX(mr, dx, others);
      if (Math.abs(m - dx) > 1e-6) return 0;
      mate.x += dx;
    }
    if (onTop) mate.x += sweepX(mr, dx, others);
    o.x += dx; o.moved += Math.abs(dx);
    return dx;
  }

  // ---------------------------------------------------------------- 水
  throwVx(p: Player): number { const w = this.t.water; return p.facing * (w.minThrow + (w.maxThrow - w.minThrow) * Math.max(0, p.charge)); }

  private throwWater(p: Player): void {
    const x = p.x + p.facing * 30, y = p.y - HAND;
    this.drops.push({ x, y, px: x, py: y, vx: this.throwVx(p), vy: -this.t.water.liftSpeed });
    p.water = false;
  }

  /** 瞄准时画出的抛物线 */
  aimPath(p: Player): { x: number; y: number }[] {
    if (p.charge < 0) return [];
    const out = [], g = this.t.water.gravity, vx = this.throwVx(p), solids = this.solids();
    for (let i = 0; i < 56; i++) {
      const s = i * 0.025, x = p.x + p.facing * 30 + vx * s, y = p.y - HAND - this.t.water.liftSpeed * s + (g * s * s) / 2;
      if (i % 3 === 0) out.push({ x, y });
      if (solids.some((r) => x > r.x && x < r.x + r.w && y > r.y && y < r.y + r.h)) { out.push({ x, y }); break; } // 撞到墙或地就停，看得出会泼到哪
    }
    return out;
  }

  private stepWater(): void {
    for (const s of this.splashes) s.age += STEP;
    this.splashes = this.splashes.filter((s) => s.age < 0.7);
    const solids = this.solids();
    this.drops = this.drops.filter((d) => {
      d.px = d.x; d.py = d.y;
      d.vy += this.t.water.gravity * STEP;
      d.x += d.vx * STEP; d.y += d.vy * STEP;
      const b = this.bear, bt = this.t.bear;
      const onBear = !!b && b.task.k !== 'gone' && d.vy > 0 && near(d.x, b.x, bt.width / 2) && d.y > this.level.floorY - bt.height;
      const onSolid = solids.some((r) => d.x > r.x && d.x < r.x + r.w && d.y > r.y && d.y < r.y + r.h);
      if (!onBear && !onSolid) return true;
      this.splash(d.x, d.y, onBear);
      return false;
    });
  }

  private splash(x: number, y: number, onBear: boolean): void {
    const w = this.t.water, z = this.z;
    let hit = false;
    for (const p of this.players) if (near(p.x, x, w.splashRadius) && Math.abs(p.y - p.h / 2 - y) < w.splashRadius + p.h / 2) this.wash(p);
    for (const o of this.pushables) if (near(o.x, x, w.splashRadius)) o.sooted = false;
    if (z.fire && near(z.fire.x, x, this.t.fire.douseRadius) && y > this.level.floorY - 200) { this.fireOn = false; this.fireLeft = this.t.fire.relightSeconds; }
    const b = this.bear;
    if (b && z.bear) {
      if (onBear && !z.fire) {
        if (sleeveDown(b)) {
          hit = true; this.hits++;
          b.task = { k: 'wipe', left: this.t.bear.wipeSeconds };
          b.suspicion = Math.max(b.suspicion, 30);
          this.say(`hit${Math.min(3, this.hits)}`);
          if (this.hits >= this.t.hitsToWin) { this.phase = 'won'; this.events.push({ phase: 'won' }); }
        } else if (b.task.k !== 'chase' && b.task.k !== 'wipe') {
          this.say('blocked');
          hear(b, z.bear.bounds[0], 'noise', z.bear, this.t);
        }
      } else hear(b, x, 'noise', z.bear, this.t);
    }
    this.splashes.push({ x, y, age: 0, hit });
  }

  private stepWet(): void {
    const w = this.z.trough?.wet;
    if (!w || !this.wetActive) return;
    for (const p of this.players) if (p.x > w[0] && p.x < w[1]) this.wash(p);
    for (const o of this.pushables) if (o.x + o.w / 2 > w[0] && o.x - o.w / 2 < w[1]) o.sooted = false;
  }

  // ---------------------------------------------------------------- 熊
  private updateHidden(): void {
    for (const p of this.players) p.hidden = p.sooted && !this.isLit(p.x) && p.grounded && (p.crouch || Math.abs(p.vx) < 5);
  }

  senses(): Senses {
    const covers: Cover[] = [
      ...this.level.solids.filter((s) => s.cover).map((s) => ({ x: s.x + s.w / 2, w: s.w, h: s.h, reach: 220 })),
      ...this.pushables.map((o) => ({ x: o.x, w: o.w, h: o.h, reach: o.w / 2 + 75 })),
    ];
    const mover = (sooted: boolean) => this.pushables.find((o) => o.moved > 0.01 && o.sooted === sooted)?.x;
    return {
      targets: this.players.map((p) => ({
        who: p.who, x: p.x, feet: p.y, h: p.h, sootHidden: p.hidden, lit: this.isLit(p.x),
        ignore: p.bundled || p.grace > 0 || p.x < this.z.from || p.x > this.z.to,
      })),
      solids: this.solids().slice(1), covers,
      sootedMover: mover(true), plainMover: mover(false), floorY: this.level.floorY,
    };
  }

  private stepBearHere(): void {
    const b = this.bear, z = this.z;
    if (!b || !z.bear) return;
    stepBear(b, this.senses(), {
      spec: z.bear, fireSpot: z.fire && z.fire.x + 100, fireLeft: this.fireLeft, fireOut: !!z.fire && !this.fireOn && !this.solved,
      chaseMin: z.trough && !this.plugged ? z.trough.wet[1] + 60 : -Infinity, // 熊怕水，会洗掉脸上的灰
    }, this.t.bear, {
      say: (k) => this.say(k),
      relit: () => { this.fireOn = true; },
      caught: (who) => {
        const p = this.players[who];
        p.bundled = true; p.bundleLeft = this.t.rescue.limitSeconds; p.charge = -1; p.target = ''; p.progress = 0;
        this.stats[this.zone].catches++;
      },
    });
  }

  private stepBundles(): void {
    const [a, b] = this.players;
    let fail = a.bundled && b.bundled;
    for (const p of this.players) if (p.bundled) {
      const helping = this.players[p.who === 0 ? 1 : 0].target === 'rescue';
      if (!helping) p.bundleLeft -= STEP; // 正在解的时候不倒数
      if (p.bundleLeft <= 0) fail = true;
      // 门还没开，姐姐根本过不去，不让人白等
      if (p.who === 1 && this.z.inner && !this.innerOpen && p.x > this.z.inner.x) fail = true;
    }
    if (fail) { this.phase = 'failed'; this.phaseLeft = this.t.restartSeconds; this.events.push({ phase: 'failed' }); }
  }

  private stepExit(): void {
    const z = this.z;
    if (!z.gate || !z.exit) return;
    const ready = z.trough || this.solved;
    const [x0, x1] = z.exit;
    const inside = (p: Player) => !p.bundled && p.x > x0 && p.x < z.gate!.x + 200 && (p.x <= x1 + 80 || this.gates[this.zone]);
    if (ready && !this.gates[this.zone] && this.players.every(inside)) {
      this.gates[this.zone] = true;
      this.plugged = true; // 都到过门口了，往回跑也不会再被水拦住
    }
    const beyond = z.gate.x + z.gate.w + 10;
    if (this.gates[this.zone] && this.players.every((p) => p.x - this.body(p.who).width / 2 > beyond)) this.loadZone(this.zone + 1);
  }

  /** 屏幕上的按键提示 */
  prompt(p: Player): Prompt | null {
    if (p.bundled || this.phase !== 'play') return null;
    const hold = this.holdTarget(p);
    const names: Record<string, string> = { rescue: '解开围裙', trough: '举起竹槽', latch: '拨开门闩', rope: '拉绳', plug: '塞住水口' };
    if (hold) return { key: 'act', text: names[hold.id], progress: hold.seconds && p.target === hold.id ? p.progress / hold.seconds : 0 };
    if (p.who === 0) {
      if (!p.water && (this.z.jars ?? []).some((x) => near(p.x, x, 80))) return { key: 'act', text: '舀水', progress: 0 };
      const o = this.pushables.find((q) => Math.abs(q.x - p.x) - q.w / 2 - this.body(0).width / 2 < 6 && p.y > q.y - q.h + 1);
      if (o) return { key: 'act', text: '抓住（可以往回拉）', progress: 0 };
      return null;
    }
    if (this.nearPot(p) && (p.ash < this.t.ash.handfuls || !p.sooted)) return { key: 'ability', text: '取灰抹身', progress: 0 };
    if (p.ash > 0 && this.sootTarget(p)) return { key: 'ability', text: '把桶抹黑', progress: 0 };
    return null;
  }

  drainEvents(): SimEvent[] { const e = this.events; this.events = []; return e; }

  /** 给测试脚本看的状态，纯数据 */
  snapshot() {
    const b = this.bear;
    return {
      zone: this.zone, zoneId: this.z.id, phase: this.phase, time: this.time, solved: this.solved,
      gate: this.gates[this.zone], fireOn: this.fireOn, fireLeft: this.fireLeft, plugged: this.plugged, troughHeld: this.troughHeld, hits: this.hits, innerOpen: this.innerOpen,
      drops: this.drops.length,
      players: this.players.map((p) => ({ x: p.x, y: p.y, vx: p.vx, h: p.h, facing: p.facing, grounded: p.grounded, crouch: p.crouch, bundled: p.bundled, water: p.water, charge: p.charge, sooted: p.sooted, ash: p.ash, hidden: p.hidden, meowCooldown: p.meowCooldown, progress: p.progress })),
      bear: b && { x: b.x, facing: b.facing, task: b.task.k, why: b.task.k === 'go' ? b.task.why : '', left: b.task.k === 'listen' ? b.task.left : 0, suspicion: b.suspicion, mood: this.mood(), meowDeaf: b.meowDeaf },
      pushables: this.pushables.map((o) => ({ id: o.id, x: o.x, w: o.w, h: o.h, sooted: o.sooted })),
      stats: this.stats,
    };
  }
}
export type Snapshot = ReturnType<Ch2Sim['snapshot']>;
