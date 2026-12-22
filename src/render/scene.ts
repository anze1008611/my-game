import Phaser from 'phaser';
import type { Ch2Sim, Prompt } from '../chapters/ch2';
import type { Mood } from '../systems/bear';
import { sightOf, sleeveDown } from '../systems/bear';
import type { Player } from '../systems/players';
import { HALF, VIEW_H, splitView } from '../systems/camera';

/** 灰盒配色。朱红只给危险用。 */
const C = {
  night: 0x161a3a, wall: 0x20264f, beam: 0x2b3264, floor: 0x0d1027, solid: 0x3c4478, edge: 0x5a64a0,
  warm: 0xffb347, fire: 0xffa02e, water: 0x7fd4ff, soot: 0x0b0b12, clay: 0x8a5a3c, wood: 0x9c7443, rope: 0xd8c48a, metal: 0x9aa3b8,
  xiu: 0x2fa7c9, mei: 0xf2a0b5, meiScarf: 0xffe08a, skin: 0xf3d3b5, hair: 0x14121c,
  bear: 0x4a3b52, bearCoat: 0x5d4a66, danger: 0xe0402a, paper: 0xf5ecd7, ok: 0x9be08a,
};
const MOOD: Record<Mood, { color: number; alpha: number; mark: string }> = {
  calm: { color: 0xf5ecd7, alpha: 0.10, mark: '' },
  suspicious: { color: 0xffd23f, alpha: 0.20, mark: '?' },
  search: { color: 0xff8c2e, alpha: 0.26, mark: '??' },
  chase: { color: 0xe0402a, alpha: 0.34, mark: '!!' },
};
const mix = (a: number, b: number, t: number) => a + (b - a) * t;

export interface ViewState { sim: Ch2Sim; alpha: number; running: boolean; keyFor: (who: 0 | 1, key: Prompt['key']) => string }

/** 只负责把 Ch2Sim 画出来，不改任何规则 */
export class ViewScene extends Phaser.Scene {
  private bg!: Phaser.GameObjects.Graphics;
  private g!: Phaser.GameObjects.Graphics;
  private right!: Phaser.Cameras.Scene2D.Camera;
  private prompts: Phaser.GameObjects.Text[] = [];
  private names: Phaser.GameObjects.Text[] = [];
  private marks!: Phaser.GameObjects.Text;
  private labels: Phaser.GameObjects.Text[] = [];
  private labelZone = -1;
  private t = 0;
  split = 0;

  constructor(private readonly frame: (now: number) => ViewState | null) { super('view'); }

  create(): void {
    this.bg = this.add.graphics();
    this.g = this.add.graphics().setDepth(2);
    const style = (size: number, color = '#f5ecd7'): Phaser.Types.GameObjects.Text.TextStyle => ({
      fontFamily: '"PingFang SC","Microsoft YaHei","Noto Sans CJK SC","Noto Sans SC",sans-serif', fontSize: `${size}px`, color, fontStyle: 'bold', stroke: '#0d1027', strokeThickness: 6, align: 'center',
    });
    this.names = [0, 1].map((w) => this.add.text(0, 0, w ? '细妹' : '阿秀', style(22, w ? '#ffc4d2' : '#8fe0f5')).setOrigin(0.5, 1).setDepth(3));
    // 阿秀的提示在头顶，细妹的在脚下，两人站近了也不重叠
    this.prompts = [0, 1].map((w) => this.add.text(0, 0, '', style(26)).setOrigin(0.5, w ? 0 : 1).setDepth(10));
    this.marks = this.add.text(0, 0, '', style(56)).setOrigin(0.5, 1).setDepth(9);
    this.cameras.main.setViewport(0, 0, HALF, VIEW_H).setBackgroundColor(C.night);
    this.right = this.cameras.add(HALF, 0, HALF, VIEW_H).setBackgroundColor(C.night);
  }

  update(): void {
    const v = this.frame(performance.now());
    if (!v) return;
    const { sim, alpha } = v;
    if (v.running) this.t = sim.time;
    if (this.labelZone !== sim.zone) this.labelProps(sim);
    const at = (p: { x: number; px: number }) => mix(p.px, p.x, alpha);
    const [a, b] = sim.players;
    const view = splitView(at(a), at(b), sim.level.width);
    this.split = view.split;
    this.cameras.main.setScroll(Math.round(view.left - HALF / 2), 0);
    this.right.setScroll(Math.round(view.right - HALF / 2), 0);

    this.drawRoom(sim);
    const g = this.g.clear();
    this.drawProps(g, sim);
    this.drawBear(g, sim, alpha);
    for (const o of sim.pushables) this.drawPushable(g, sim, at(o), o);
    for (const p of sim.players) this.drawPlayer(g, sim, p, at(p), mix(p.py, p.y, alpha), v);
    this.drawWater(g, sim, alpha);
  }

  /** 物件的名字，每关建一次 */
  private labelProps(sim: Ch2Sim): void {
    this.labelZone = sim.zone;
    this.labels.forEach((l) => l.destroy());
    const z = sim.z, f = sim.level.floorY, out: [number, number, string][] = [];
    z.pots?.forEach((x) => out.push([x, f - 92, '锅灰']));
    z.jars?.forEach((x) => out.push([x, f - 122, '水缸']));
    if (z.latch) out.push([z.latch.x, z.latch.y - 190, '门闩']);
    if (z.fire) out.push([z.fire.x, f - 210, '灶火']);
    if (z.rope) out.push([z.rope.x, f - 300, '拉绳']);
    if (z.trough) out.push([z.trough.handle, f - 330, '竹槽']);
    if (z.plug) out.push([z.plug.x, f - 260, '水口']);
    if (z.gate) out.push([z.gate.x - 110, 330, '门：两人到齐才开']);
    this.labels = out.map(([x, y, s]) => this.add.text(x, y, s, {
      fontFamily: '"PingFang SC","Microsoft YaHei","Noto Sans CJK SC","Noto Sans SC",sans-serif', fontSize: '20px', color: '#c9cdea', stroke: '#0d1027', strokeThickness: 4,
    }).setOrigin(0.5, 1).setDepth(1));
  }

  private drawRoom(sim: Ch2Sim): void {
    const g = this.bg.clear(), { floorY: f, width: w, zones, solids } = sim.level;
    zones.forEach((z, i) => {
      g.fillStyle(i % 2 ? C.wall : 0x1c2247).fillRect(z.from, 0, z.to - z.from, f);
      for (let x = z.from + 180; x < z.to; x += 360) g.fillStyle(C.beam, 0.55).fillRect(x, 0, 26, f);
      g.fillStyle(C.beam, 0.8).fillRect(z.from, 90, z.to - z.from, 22);
      if (z.fire && i === sim.zone && sim.fireOn) {
        const [x0, x1] = z.fire.light, flick = 0.24 + 0.03 * Math.sin(this.t * 9);
        g.fillStyle(C.warm, flick).fillRect(x0, 0, x1 - x0, f);
        g.fillStyle(C.warm, 0.12).fillRect(z.fire.x - 260, 300, 520, f - 300);
      }
      if (z.exit && i === sim.zone) g.fillStyle(C.ok, 0.10).fillRect(z.exit[0], 400, z.exit[1] - z.exit[0], f - 400);
      if (z.gate) {
        g.fillStyle(C.solid).fillRect(z.gate.x, 0, z.gate.w, 400);
        if (sim.gates[i]) g.fillStyle(C.ok, 0.8).fillRect(z.gate.x, 400, z.gate.w, 14);
        else g.fillStyle(C.wood).fillRect(z.gate.x, 400, z.gate.w, f - 400).lineStyle(3, C.soot, 0.6).strokeRect(z.gate.x, 400, z.gate.w, f - 400);
      }
      if (z.inner) {
        const lift = i === sim.zone ? sim.innerLift : i < sim.zone ? 1 : 0;
        g.fillStyle(C.solid).fillRect(z.inner.x, z.inner.y - z.inner.h * lift, z.inner.w, z.inner.h).lineStyle(3, C.edge).strokeRect(z.inner.x, z.inner.y - z.inner.h * lift, z.inner.w, z.inner.h);
      }
    });
    g.fillStyle(C.floor).fillRect(-200, f, w + 400, 300);
    g.fillStyle(C.edge, 0.6).fillRect(-200, f, w + 400, 4);
    for (const s of solids) if (s.x >= 0 && s.x < w) g.fillStyle(C.solid).fillRect(s.x, s.y, s.w, s.h).lineStyle(3, C.edge).strokeRect(s.x, s.y, s.w, s.h);
  }

  private drawProps(g: Phaser.GameObjects.Graphics, sim: Ch2Sim): void {
    const z = sim.z, f = sim.level.floorY;
    z.pots?.forEach((x) => { g.fillStyle(C.soot).fillEllipse(x, f - 36, 110, 74).fillStyle(0x2a2a38).fillRect(x - 60, f - 66, 120, 12); });
    z.jars?.forEach((x) => { g.fillStyle(C.clay).fillRoundedRect(x - 44, f - 104, 88, 104, 22).fillStyle(C.water).fillEllipse(x, f - 98, 70, 18); });
    if (z.latch) g.fillStyle(sim.solved ? C.ok : C.metal).fillRect(z.latch.x - 26, z.latch.y - 150 - (sim.solved ? 26 : 0), 52, 16);
    if (z.fire) {
      g.fillStyle(C.clay).fillRect(z.fire.x - 60, f - 60, 120, 60);
      if (sim.fireOn) {
        const h = 70 + 12 * Math.sin(this.t * 13);
        g.fillStyle(C.fire).fillTriangle(z.fire.x - 40, f - 56, z.fire.x + 40, f - 56, z.fire.x + 6 * Math.sin(this.t * 7), f - 56 - h);
        g.fillStyle(0xffe08a).fillTriangle(z.fire.x - 18, f - 56, z.fire.x + 18, f - 56, z.fire.x, f - 60 - h / 2);
      } else { // 重新点着的倒计时
        const k = sim.fireLeft / sim.t.fire.relightSeconds;
        g.fillStyle(0x3a3a48).fillRect(z.fire.x - 60, f - 150, 120, 14).fillStyle(C.fire).fillRect(z.fire.x - 60, f - 150, 120 * (1 - k), 14);
      }
    }
    if (z.rope) {
      const pull = sim.solved ? 60 : 0;
      g.lineStyle(8, C.rope).lineBetween(z.rope.x, 110, z.rope.x, f - 190 + pull).fillStyle(C.rope).fillCircle(z.rope.x, f - 180 + pull, 16);
    }
    if (z.trough) {
      const { handle: h, wet } = z.trough, up = sim.troughHeld ? 40 : 0, y = f - 270;
      g.lineStyle(16, C.ok, 0.9).lineBetween(h - 40, y - up, wet[1] + 60, y + 10 + up * 0.2);
      g.fillStyle(C.rope).fillRect(h - 6, y - up, 12, 90);
      if (sim.wetActive) {
        g.fillStyle(C.water, 0.13).fillRect(wet[0], y, wet[1] - wet[0], f - y);
        g.lineStyle(4, C.water, 0.85);
        for (let i = 0; i < 9; i++) {
          const x = wet[0] + 16 + i * ((wet[1] - wet[0] - 32) / 8), k = (this.t * 1.7 + i * 0.37) % 1;
          g.lineBetween(x, y + k * 250, x, y + k * 250 + 26);
        }
        g.fillStyle(C.water, 0.5).fillRect(wet[0], f - 6, wet[1] - wet[0], 6);
      }
    }
    if (z.plug) {
      g.fillStyle(C.metal).fillRect(z.plug.x - 30, f - 240, 60, 40);
      if (sim.plugged) g.fillStyle(C.wood).fillRect(z.plug.x - 16, f - 204, 32, 26); else g.fillStyle(C.water).fillCircle(z.plug.x, f - 194 + 10 * ((this.t * 2) % 1), 8);
    }
  }

  private drawPushable(g: Phaser.GameObjects.Graphics, sim: Ch2Sim, x: number, o: Ch2Sim['pushables'][number]): void {
    const r = { x: x - o.w / 2, y: o.y - o.h };
    g.fillStyle(o.sooted ? 0x1d1a22 : C.wood).fillRect(r.x, r.y, o.w, o.h).lineStyle(4, o.sooted ? 0x55506a : 0xc79a62).strokeRect(r.x, r.y, o.w, o.h);
    for (const k of [0.25, 0.75]) g.lineBetween(r.x, r.y + o.h * k, r.x + o.w, r.y + o.h * k);
    if (sim.z.trough && !o.sooted) g.lineStyle(2, C.wood, 0.7).strokeCircle(x, r.y - 14, 6);
  }

  private drawPlayer(g: Phaser.GameObjects.Graphics, sim: Ch2Sim, p: Player, x: number, y: number, v: ViewState): void {
    const body = sim.body(p.who), w = body.width, h = p.h, top = y - h, f = p.facing, mei = p.who === 1;
    if (p.bundled) { // 被围裙兜住
      g.fillStyle(C.danger).fillEllipse(x, y - h * 0.4, w * 1.6, h * 0.8).fillStyle(C.skin).fillCircle(x, y - h * 0.8, w * 0.3);
      g.lineStyle(8, C.paper, 0.35).strokeCircle(x, y - h - 40, 26).lineStyle(8, C.danger).beginPath().arc(x, y - h - 40, 26, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * (p.bundleLeft / sim.t.rescue.limitSeconds)).strokePath();
    } else {
      const lean = Math.abs(p.vx) > 5 ? 4 * f : 0, step = p.grounded && Math.abs(p.vx) > 5 ? Math.sin(this.t * 18) * 10 : 0;
      const coat = p.sooted ? 0x24202b : mei ? C.mei : C.xiu;
      g.fillStyle(C.hair).fillRect(x - 14 + step, y - 16, 12, 16).fillRect(x + 2 - step, y - 16, 12, 16);
      g.fillStyle(coat).fillRoundedRect(x - w / 2, top + h * 0.34, w, h * 0.6, 8);
      const hr = mei ? 25 : 27, hy = top + hr;
      g.fillStyle(C.hair).fillCircle(x + lean, hy, hr);
      if (mei) g.fillCircle(x + lean - 20, hy - 14, 10).fillCircle(x + lean + 20, hy - 14, 10); // 两个小髻
      else g.fillRect(x + lean - f * 30 - 6, hy, 12, h * 0.42); // 一条长辫
      g.fillStyle(p.sooted ? 0x4a3f45 : C.skin).fillCircle(x + lean + f * 7, hy + 4, hr * 0.68);
      g.fillStyle(0xffffff).fillCircle(x + lean + f * 14, hy, 5).fillStyle(C.hair).fillCircle(x + lean + f * 16, hy, 2.6);
      if (mei) g.fillStyle(p.sooted ? 0x6b5f3d : C.meiScarf).fillRect(x - w / 2, top + h * 0.34, w, 12);
      else g.fillStyle(C.paper).fillRect(x - w / 2 + 8, top + h * 0.55, w - 16, h * 0.34); // 白围裙
      // 抹灰后仍留一圈亮边，自己人找得到
      g.lineStyle(3, mei ? C.mei : C.xiu, p.sooted ? 0.95 : 0.4).strokeRoundedRect(x - w / 2, top + h * 0.34, w, h * 0.6, 8);
      if (p.grace > 0 && Math.sin(this.t * 20) > 0) g.lineStyle(4, C.ok).strokeRoundedRect(x - w / 2 - 8, top - 6, w + 16, h + 8, 12);
      if (p.water) g.fillStyle(C.wood).fillRect(x + f * 26 - 16, top + h * 0.5, 32, 14).fillStyle(C.water).fillEllipse(x + f * 26, top + h * 0.5, 28, 10);
      for (let i = 0; i < p.ash; i++) g.fillStyle(C.soot).fillCircle(x - 10 + i * 20, top - 16, 7).lineStyle(2, C.paper, 0.8).strokeCircle(x - 10 + i * 20, top - 16, 7);
    }
    const name = this.names[p.who].setPosition(x, top - (p.bundled ? 76 : p.ash ? 30 : 8));
    const label = `${mei ? '细妹' : '阿秀'}${p.hidden ? '（藏好了）' : ''}`;
    if (name.text !== label) name.setText(label);

    if (p.charge >= 0) {
      const path = sim.aimPath(p);
      path.forEach((q, i) => g.fillStyle(C.water, 0.9 - i * 0.03).fillCircle(q.x, q.y, 7));
      const end = path[path.length - 1];
      if (end && end.y > sim.level.floorY - 40) g.lineStyle(4, C.water, 0.7).strokeEllipse(end.x, sim.level.floorY - 4, sim.t.water.splashRadius * 2, 22);
      else if (end) g.lineStyle(6, C.danger).lineBetween(end.x - 14, end.y - 14, end.x + 14, end.y + 14).lineBetween(end.x - 14, end.y + 14, end.x + 14, end.y - 14); // 会撞墙
    }
    const prompt = sim.prompt(p), text = this.prompts[p.who].setVisible(!!prompt);
    if (prompt) {
      const s = `${v.keyFor(p.who, prompt.key)}  ${prompt.text}`;
      if (text.text !== s) text.setText(s);
      const barY = mei ? y + 6 : name.y - 42;
      text.setPosition(x, mei ? y + 14 : barY - 2);
      if (prompt.progress > 0) g.fillStyle(C.soot, 0.8).fillRect(x - 60, barY, 120, 12).fillStyle(C.ok).fillRect(x - 58, barY + 2, 116 * Math.min(1, prompt.progress), 8);
    }
  }

  private drawBear(g: Phaser.GameObjects.Graphics, sim: Ch2Sim, alpha: number): void {
    const b = sim.bear;
    this.marks.setVisible(false);
    if (!b || b.task.k === 'gone') return;
    const x = mix(b.px, b.x, alpha), f = b.facing, floor = sim.level.floorY, t = sim.t.bear, top = floor - t.height, mood = sim.mood(), m = MOOD[mood];
    const k = b.task.k, blind = k === 'gloat' || k === 'wipe' || k === 'leave' || k === 'retreat';
    if (!blind) { // 视线：照到哪里，哪里会被看见
      let len = sightOf(b, t);
      const wall = sim.z.inner;
      if (wall && !sim.innerOpen && f < 0) len = Math.min(sim.fireOn ? 9999 : len, x - wall.x - wall.w);
      const [lo, hi] = [sim.z.from, sim.z.to], end = Math.max(lo, Math.min(hi, x + f * len));
      g.fillStyle(m.color, k === 'listen' ? 0.05 : m.alpha).fillTriangle(x + f * 40, top + 30, end, floor, end, floor - 240).fillTriangle(x + f * 40, top + 30, x + f * 40, floor, end, floor);
      g.lineStyle(4, m.color, k === 'listen' ? 0.2 : 0.55).lineBetween(end, floor - 240, end, floor);
    }
    const up = k === 'listen' ? -14 : 0;
    g.fillStyle(C.bearCoat).fillRoundedRect(x - t.width / 2, top + 80, t.width, t.height - 80, 26);
    g.fillStyle(C.bear).fillCircle(x + f * 14, top + 56 + up, 54);
    g.fillStyle(C.danger).fillRoundedRect(x - 48, top - 6 + up, 100, 30, 14).fillTriangle(x - f * 44, top + 10 + up, x - f * 84, top + 44 + up, x - f * 36, top + 40 + up); // 朱红头巾
    const face = x + f * 40, clean = sim.hits / sim.t.hitsToWin;
    g.fillStyle(clean > 0 ? 0x7a5230 : C.soot, 1).fillEllipse(face, top + 66 + up, 40, 44);
    if (clean < 1) g.fillStyle(C.soot, 1 - clean).fillEllipse(face, top + 66 + up, 40, 44);
    g.fillStyle(0xfff3a0).fillCircle(face + f * 4, top + 52 + up, 6);
    if (sleeveDown(b)) g.fillStyle(C.bear).fillRoundedRect(x + f * 30 - 16, top + 120, 32, 90, 14).lineStyle(5, C.ok).strokeCircle(face, top + 66 + up, 40);
    else g.fillStyle(0x76607f).fillRoundedRect(Math.min(face - 12, face + f * 26 - 12), top + 58, 50, 78, 14); // 袖子挡着脸
    g.fillStyle(C.soot, 0.8).fillRect(x - 62, top - 42, 124, 14).fillStyle(m.color).fillRect(x - 60, top - 40, 120 * (b.suspicion / 100), 10);
    const mark = k === 'listen' ? '听…' : k === 'wipe' ? '擦脸' : k === 'gloat' ? '哼～' : m.mark;
    if (mark) {
      this.marks.setVisible(true).setPosition(x, top - 48).setTint(k === 'listen' ? C.ok : m.color);
      if (this.marks.text !== mark) this.marks.setText(mark);
    }
  }

  private drawWater(g: Phaser.GameObjects.Graphics, sim: Ch2Sim, alpha: number): void {
    for (const d of sim.drops) g.fillStyle(C.water).fillCircle(mix(d.px, d.x, alpha), mix(d.py, d.y, alpha), 16);
    for (const s of sim.splashes) {
      const k = s.age / 0.7;
      g.lineStyle(6, s.hit ? C.ok : C.water, 1 - k).strokeCircle(s.x, s.y - 10, 30 + 90 * k);
      for (let i = 0; i < 6; i++) g.fillStyle(C.water, 1 - k).fillCircle(s.x + Math.cos(i) * 110 * k, s.y - 20 - Math.abs(Math.sin(i * 2)) * 80 * k, 7);
    }
    for (const p of sim.players) if (p.who === 1 && p.meowCooldown > sim.t.meowCooldownSeconds - 0.6) { // 猫叫的声波，没声音也看得见
      const k = (sim.t.meowCooldownSeconds - p.meowCooldown) / 0.6;
      for (const o of [0, 0.25]) g.lineStyle(5, C.mei, Math.max(0, 1 - k - o)).strokeCircle(p.x, p.y - 90, 40 + 200 * (k + o));
    }
  }
}
