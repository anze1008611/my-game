import Phaser from 'phaser';
import { Ch2Sim } from './chapters/ch2';
import { FixedClock } from './core/clock';
import { DataError, loadData } from './core/data';
import { keyName, Keys, readPad } from './core/input';
import { Perf } from './core/perf';
import type { GameData, PlayerInput, Who } from './core/types';
import { ViewScene, type ViewState } from './render/scene';
import { VIEW_H, VIEW_W } from './systems/camera';
import { button, el } from './ui/dom';
import { Hud, type Lang } from './ui/hud';
import { keyTest } from './ui/keytest';

type Screen = 'title' | 'play' | 'pause' | 'keytest' | 'end';
const SAVE = 'xiongjiapo.settings';

class App {
  screen: Screen = 'title';
  sim: Ch2Sim;
  keys: Keys;
  hud: Hud;
  perf = new Perf();
  lang: Lang = 'zh';
  schemeIndex = 0;
  private clock = new FixedClock();
  private last = 0;
  private simTime = 0; private simFrames = 0;
  private menu: HTMLElement | null = null;
  private tick: (() => void) | null = null;
  private padStart = false;
  private scene: ViewScene;
  private game: Phaser.Game;
  private ui = document.getElementById('ui')!;

  constructor(private data: GameData) {
    this.load();
    this.keys = new Keys(data.controls.schemes[this.schemeIndex]);
    this.keys.padSwap = this.saved.padSwap ?? false;
    this.sim = this.newSim(0);
    this.hud = new Hud(data.story);
    this.ui.append(this.hud.node);
    this.scene = new ViewScene((now) => this.frame(now));
    this.game = new Phaser.Game({
      type: Phaser.AUTO, width: VIEW_W, height: VIEW_H, parent: 'game', backgroundColor: '#0d1027', banner: false, disableContextMenu: true,
      scale: { mode: Phaser.Scale.FIT, autoCenter: Phaser.Scale.CENTER_BOTH },
      audio: { noAudio: true }, input: { keyboard: false, mouse: false, touch: false, gamepad: false },
      scene: this.scene,
    });
    this.listen();
    this.title();
  }

  // ---- 设置存在浏览器里，存不了也不影响玩
  private saved: { lang?: Lang; scheme?: number; padSwap?: boolean } = {};
  private load(): void {
    try { this.saved = JSON.parse(localStorage.getItem(SAVE) ?? '{}') ?? {}; } catch { this.saved = {}; }
    this.lang = this.saved.lang === 'en' ? 'en' : 'zh';
    this.schemeIndex = this.data.controls.schemes[this.saved.scheme ?? 0] ? this.saved.scheme ?? 0 : 0;
  }
  private save(): void {
    this.saved = { lang: this.lang, scheme: this.schemeIndex, padSwap: this.keys.padSwap };
    try { localStorage.setItem(SAVE, JSON.stringify(this.saved)); } catch { /* 隐私模式下存不了 */ }
  }

  private listen(): void {
    const fit = () => this.ui.style.setProperty('--scale', String(Math.min(innerWidth / VIEW_W, innerHeight / VIEW_H)));
    addEventListener('resize', fit); fit();
    addEventListener('keydown', (e) => {
      if (e.ctrlKey || e.metaKey || e.altKey) return;
      const playing = this.screen === 'play', testing = this.screen === 'keytest';
      if (e.code === 'F3') { e.preventDefault(); if (!e.repeat) this.hud.showF3 = !this.hud.showF3; return; }
      if (e.code === 'Escape' || (e.code === 'KeyP' && !testing)) {
        e.preventDefault();
        if (e.repeat) return;
        if (playing) this.pause(); else if (this.screen === 'pause') this.resume(); else if (testing) this.menu?.querySelector<HTMLButtonElement>('button.main')?.click();
        return;
      }
      if (playing || testing) {
        if (e.code !== 'F5' && e.code !== 'F11' && e.code !== 'F12' && (playing || e.code !== 'Enter')) e.preventDefault();
        if (playing && !e.repeat) {
          if (e.code === 'Tab') return this.keys.swap();
          if (e.code === 'KeyH') this.hud.showHint = !this.hud.showHint;
        }
        this.keys.down(e.code);
      } else if (e.code.startsWith('Arrow')) { e.preventDefault(); this.moveFocus(e.code === 'ArrowDown' || e.code === 'ArrowRight' ? 1 : -1); }
    });
    addEventListener('keyup', (e) => this.keys.up(e.code));
    const away = () => { this.keys.releaseAll(); if (this.screen === 'play') this.pause('刚才切到别处，先帮你停住了。'); };
    addEventListener('blur', away);
    document.addEventListener('visibilitychange', () => { if (document.hidden) away(); });
  }

  private moveFocus(d: number): void {
    const all = [...(this.menu?.querySelectorAll('button') ?? [])];
    const i = all.indexOf(document.activeElement as HTMLButtonElement);
    all[(i + d + all.length) % all.length]?.focus();
  }

  private pollPads(): void {
    let pads: Gamepad[] = [];
    try { pads = [...(navigator.getGamepads?.() ?? [])].filter((p): p is Gamepad => !!p && p.connected && p.buttons.length >= 10); } catch { /* 有的网页框架不允许读手柄 */ }
    this.keys.setPads(pads.map(readPad));
    const start = pads.some((p) => p.buttons[9]?.pressed);
    if (start && !this.padStart) { if (this.screen === 'play') this.pause(); else if (this.screen === 'pause') this.resume(); else if (this.screen === 'title') this.start(0, null); }
    this.padStart = start;
  }

  // ---- 每一帧
  private frame(now: number): ViewState | null {
    this.perf.mark(now);
    this.pollPads();
    this.tick?.();
    const dt = this.last ? now - this.last : 0;
    this.last = now;
    const running = this.screen === 'play';
    if (running) {
      const t0 = performance.now(), n = this.clock.advance(dt);
      const input: [PlayerInput, PlayerInput] = this.keys.read();
      for (let i = 0; i < n; i++) this.sim.step(input);
      this.simTime += performance.now() - t0; this.simFrames++;
      for (const e of this.sim.drainEvents()) {
        if ('say' in e) this.hud.say(e.say, this.lang, now);
        else if ('zone' in e) this.clock.reset();
        else if (e.phase === 'play') this.keys.relax();
        else if (e.phase === 'won') setTimeout(() => this.end(), 1800);
      }
    }
    const { fps, low } = this.perf.read();
    this.perf.simMs = this.simFrames ? this.simTime / this.simFrames : 0;
    const gl = this.game.renderer?.type === Phaser.WEBGL ? 'WebGL' : 'Canvas';
    this.hud.node.hidden = !(running || this.screen === 'pause');
    this.hud.update(this.sim, {
      lang: this.lang, scheme: this.keys.scheme, active: this.keys.active, split: this.scene.split, now,
      perf: `帧率 ${fps.toFixed(0)}   最慢 1% ${low.toFixed(0)}   逻辑 ${this.perf.simMs.toFixed(2)} 毫秒/帧   ${gl}`,
    });
    return { sim: this.sim, alpha: running ? this.clock.alpha : 1, running, keyFor: (who, key) => keyName((who ? this.keys.scheme.p2 : this.keys.scheme.p1)[key]) };
  }

  // ---- 界面切换
  private open(screen: Screen, node: HTMLElement | null): void {
    this.menu?.remove();
    this.tick = null;
    this.menu = node;
    this.screen = screen;
    this.keys.releaseAll();
    if (node) { this.ui.append(node); node.querySelector<HTMLButtonElement>('button.main')?.focus(); }
  }
  private newSim(zone: number): Ch2Sim { return new Ch2Sim(this.data.level, this.data.tuning, zone); }

  private start(zone: number, mode: Who | null): void {
    this.sim = this.newSim(zone);
    this.keys.setMode(mode);
    this.hud.clearSay();
    this.resume();
  }
  private resume(): void { this.open('play', null); this.clock.reset(); this.last = 0; this.perf.skip(); }

  title(): void {
    const s = this.data.story, zones = ['开门闩', '灶火', '竹槽', '洗熊脸'];
    this.open('title', el('div', 'menu',
      el('h1', '', s.title[this.lang]), el('p', '', '灰盒试玩：第 2 章“灰与水”。先看好不好玩，画面以后再做。'),
      el('div', 'row', button('两人开始', () => this.start(0, null), 'main'), button('一个人练习', () => this.start(0, 0)), button('按键检测', () => this.test(() => this.title()))),
      el('p', '', '玩家 1 是阿秀，用 W A S D 和 F、G；玩家 2 是细妹，用方向键和 K、L。一个人练习时按 Tab 换人。'),
      el('div', 'row', '直接从某一段开始：', ...this.data.level.zones.map((z, i) => button(`${i + 1} ${zones[i] ?? z.id}`, () => this.start(i, null)))),
      el('p', '', '游戏中：H 看提示，Esc 暂停，F3 看帧率。')));
  }

  private pause(note = ''): void {
    const solo = this.keys.active !== null;
    this.open('pause', el('div', 'menu', el('h2', '', '暂停'), note && el('p', '', note),
      button('继续', () => this.resume(), 'main'),
      el('div', 'row', button('从检查点重来', () => { this.sim.restart(); this.keys.relax(); this.resume(); }), button('重玩这一章', () => this.start(0, this.keys.active))),
      el('div', 'row', button(solo ? '改成两人一起玩' : '改成一个人练习', () => { this.keys.setMode(solo ? null : 0); this.resume(); }), button('按键检测', () => this.test(() => this.pause()))),
      el('div', 'row',
        button(`键位：${this.keys.scheme.name}`, () => { this.nextScheme(); this.pause(); }),
        button(`手柄：${this.keys.padSwap ? '已对调' : '一个给细妹，两个各一'}`, () => { this.keys.padSwap = !this.keys.padSwap; this.save(); this.pause(); }),
        button(`字幕：${this.lang === 'zh' ? '中文' : 'English'}`, () => { this.lang = this.lang === 'zh' ? 'en' : 'zh'; this.save(); this.pause(); })),
      button('回到标题', () => this.title())));
  }

  private nextScheme(): void {
    this.schemeIndex = (this.schemeIndex + 1) % this.data.controls.schemes.length;
    this.keys.scheme = this.data.controls.schemes[this.schemeIndex];
    this.save();
  }
  private test(back: () => void): void {
    const t = keyTest(this.keys.scheme, this.keys.held, back, () => { this.nextScheme(); this.test(back); });
    this.open('keytest', t.node);
    (document.activeElement as HTMLElement | null)?.blur(); // 免得按键误点到按钮
    this.tick = t.tick;
  }

  private end(): void {
    if (this.screen !== 'play' || this.sim.phase !== 'won') return;
    const s = this.data.story, st = this.sim.stats.filter((z) => z.seconds > 0), n1 = (v: number) => v.toFixed(1), { fps, low } = this.perf.read();
    const body = el('tbody'), report = [`熊家婆之夜 灰盒记录（${this.keys.active === null ? '两人' : '一个人练习'}） 帧率 ${fps.toFixed(0)}，最慢 1% ${low.toFixed(0)}`];
    for (const z of st) {
      const goal = s.zones[z.id].objective.zh;
      const cell = (v: string, long = false) => el('td', long ? 'long' : '', v);
      body.append(el('tr', '', cell(goal), cell(n1(z.seconds)), cell(String(z.catches)), cell(String(z.rescues)), cell(String(z.restarts)), ...z.longestIdle.map((v) => cell(n1(v), v > 8))));
      report.push(`${z.id}：${n1(z.seconds)} 秒，被兜 ${z.catches}，救人 ${z.rescues}，重来 ${z.restarts}，最长没按键 阿秀 ${n1(z.longestIdle[0])} 细妹 ${n1(z.longestIdle[1])}`);
    }
    const head = el('tr', '', ...['这一段', '用时（秒）', '被兜', '救人', '重来', '阿秀最长没按键', '细妹最长没按键'].map((h) => el('th', '', h)));
    const slot = el('div'), copy = button('复制这份记录', async () => {
      try { await navigator.clipboard.writeText(report.join('\n')); copy.textContent = '已复制'; } catch { const a = el('textarea'); a.value = report.join('\n'); a.readOnly = true; slot.replaceChildren(a); a.select(); copy.textContent = '请按 Ctrl+C 复制'; }
    });
    this.open('end', el('div', 'menu', el('h2', '', '第 2 章完'), el('p', '', s.end[this.lang]), el('table', '', el('thead', '', head), body),
      el('p', '', '红色数字表示有人干等超过 8 秒，这一段需要改。把记录复制给我，我照着调。'), slot,
      el('div', 'row', button('再玩一次', () => this.start(0, this.keys.active), 'main'), copy, button('回到标题', () => this.title()))));
  }

  /** 给测试脚本看的状态 */
  peek() { return { screen: this.screen, ...this.sim.snapshot(), perf: { ...this.perf.read(), simMs: this.perf.simMs }, split: this.scene.split }; }
}

loadData().then((d) => {
  const app = new App(d);
  Object.assign(window, { __xjp: { peek: () => app.peek() } });
}).catch((e: unknown) => {
  console.error(e);
  const why = e instanceof DataError ? e.message : '游戏没能启动。请换用最新版的 Chrome 或 Edge 再试。';
  document.body.append(el('div', 'error', el('h1', '', '打不开游戏'), el('p', '', why)));
});
