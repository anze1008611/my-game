import { noInput, type PlayerInput } from '../../src/core/types';
import type { Snapshot } from '../../src/chapters/ch2';

type P = Snapshot['players'][number];
interface Low { x: number; w: number; h: number }

/**
 * 两人合作的自动玩家：只看状态、只按键，不碰游戏内部。单元测试和浏览器测试共用。
 * 站位留有余量，松手会提前量，所以反应慢一点也能玩。
 */
export class CoopBot {
  private s!: Snapshot;
  private lastTime = 0;
  /** 两次看画面隔了多久，用来估计自己的反应延迟 */
  private lag = 1 / 60;
  private meowAt = 7050;

  next(s: Snapshot): [PlayerInput, PlayerInput] {
    this.s = s;
    if (s.time > this.lastTime) this.lag = Math.min(0.25, s.time - this.lastTime);
    this.lastTime = s.time;
    const xiu = noInput(), mei = noInput();
    const [X, M] = s.players;
    if (s.phase !== 'play' || (X.bundled && M.bundled)) return [xiu, mei];
    if (X.bundled || M.bundled) { // 先救人
      const [me, other, i] = X.bundled ? [M, X, mei] as const : [X, M, xiu] as const;
      if (Math.abs(me.x - other.x) < 75) i.act = true; else this.walk(i, me, other.x, 60);
      return [xiu, mei];
    }
    if (s.zoneId === 'intro') this.intro(xiu, mei);
    else if (s.zoneId === 'fire') this.fire(xiu, mei);
    else if (s.zoneId === 'trough') this.trough(xiu, mei);
    else this.face(xiu, mei);
    return [xiu, mei];
  }

  /** 按一下、松一下 */
  private get pulse(): boolean { return this.s.time % 0.4 < 0.2; }
  private hop(i: PlayerInput, p: P, dir: 'left' | 'right'): void { i[dir] = true; i.down = false; i.up = !p.grounded || this.s.time % 0.6 < 0.45; }

  /** 走到 x 附近：快到时放慢，遇到矮东西就跳过去 */
  private walk(i: PlayerInput, p: P, x: number, tol = 30): boolean {
    const d = x - p.x, dir = d > 0 ? 'right' : 'left';
    if (Math.abs(d) <= tol && p.grounded) return true;
    const lows: Low[] = [...this.s.pushables.map((o) => ({ x: o.x, w: o.w, h: o.h })), { x: 6075, w: 30, h: 130 }];
    const block = lows.find((o) => {
      const ahead = (o.x - p.x) * Math.sign(d);
      return ahead > -o.w / 2 - 35 && ahead - o.w / 2 < 100 && (ahead < Math.abs(d) + o.w / 2) && p.y > 900 - o.h + 5;
    });
    if (block || !p.grounded) this.hop(i, p, dir);
    else { i[dir] = true; if (Math.abs(d) < 100) i.down = true; }
    return false;
  }

  private intro(xiu: PlayerInput, mei: PlayerInput): void {
    const { players: [X, M], pushables: [crate], gate, solved } = this.s;
    const past = gate ? 1640 : 1400, placed = crate.x >= 770 && crate.x <= 870, top = 900 - crate.h;
    // 细妹
    if (solved) this.walk(mei, M, past);
    else if (M.y < 565) { if (this.walk(mei, M, 1120, 50)) mei.act = true; }
    else if (!placed) this.walk(mei, M, crate.x > 870 ? 600 : 150, 60); // 别挡着姐姐推箱子
    else if (M.grounded && M.y < top + 5) { if (M.x > 850) mei.left = true; else mei.up = this.s.time % 0.6 < 0.45; }
    else if (!M.grounded) { mei.up = true; if (M.y < 575 || M.x < crate.x) mei.right = true; else if (M.x > crate.x + 20) mei.left = true; }
    else if (this.walk(mei, M, crate.x - 130, 55)) this.hop(mei, M, 'right');
    // 阿秀
    if (solved) { this.walk(xiu, X, past); return; }
    if (placed) { if (X.y < 895) xiu.left = true; return; }
    if (X.y < 895) { xiu.up = !X.grounded; xiu[crate.x < 820 || crate.x > 1300 ? 'left' : 'right'] = true; return; }
    if (crate.x < 770) { // 要站在左边往右推
      if (X.x < crate.x) xiu.right = true; else if (X.x > crate.x + 170) xiu.left = true; else this.hop(xiu, X, 'left');
    } else if (X.x > crate.x) xiu.left = true; // 在右边就推回来
    else if (X.x < crate.x - crate.w / 2 - 40) xiu.right = true;
    else { xiu.act = true; xiu.left = true; } // 在左边就抓住往回拉
  }

  private fire(xiu: PlayerInput, mei: PlayerInput): void {
    const { players: [X, M], gate, solved, fireOn, fireLeft } = this.s;
    if (solved) { const to = gate ? 3640 : 3430; this.walk(xiu, X, to, 40); this.walk(mei, M, to, 40); return; }
    const inside = M.x > 2110;
    // 细妹：取灰，等火灭，蹲着穿过去，拉绳
    if (!M.sooted && !inside) { if (this.walk(mei, M, 1720, 45)) mei.ability = this.pulse; }
    else if (!inside && fireOn) { if (this.walk(mei, M, 2060, 35)) mei.down = true; }
    else { mei.down = true; if (Math.abs(M.x - 3240) > 40) mei[M.x < 3240 ? 'right' : 'left'] = true; else mei.act = true; }
    // 阿秀：站在水缸边就能泼到灶火。看准细妹不在落点再泼
    if (X.charge < 0 && !this.walk(xiu, X, 1890, 25)) return;
    if (!X.water) { xiu.act = this.pulse; return; }
    if (X.facing < 0) xiu.right = true; // 瞄准时不会走动，只转身
    const ahead = M.x + (inside ? 150 * 1.3 : 0), safe = Math.abs(ahead - 2560) > 170 && Math.abs(M.x - 2560) > 170;
    const due = fireOn ? M.sooted && M.x > 2000 : fireLeft < 2;
    this.aim(xiu, X, 2560, due && safe);
    if (X.charge < 0 && !(due && safe)) xiu.right = false;
  }

  /** 按住瞄准，快到合适的力道时松手。时机不对就蹲下取消。 */
  private aim(i: PlayerInput, p: P, x: number, go: boolean): void {
    if (!go) { if (p.charge >= 0) i.down = true; return; }
    const want = ((x - p.x - 30) / 1.11 - 180) / 620;
    i.ability = p.charge < 0 || p.charge + (this.lag * 1.5) / 1.2 < want;
  }

  private trough(xiu: PlayerInput, mei: PlayerInput): void {
    const { players: [X, M], pushables: [barrel], gate, plugged, troughHeld } = this.s, bear = this.s.bear!;
    const done = gate ? 5640 : 5420, blocked = barrel.x > M.x - 60 && barrel.x - M.x < 110;
    const needPot = M.ash === 0 && (!M.sooted || !barrel.sooted);
    // 细妹：抹黑自己和木桶，等姐姐举起竹槽，过去塞住水口，再到熊的右边
    if (needPot && (M.x < 4180 || plugged || !M.sooted) && !(gate && X.x > bear.x)) { if (this.walk(mei, M, 3780, 45)) mei.ability = this.pulse; }
    else if (!M.sooted && M.ash > 0) mei.ability = this.pulse;
    else if (!barrel.sooted && M.ash > 0) { if (this.walk(mei, M, barrel.x - 95, 35)) mei.ability = this.pulse; }
    else if (!plugged && M.x < 4180 && !troughHeld) { if (this.walk(mei, M, 4110, 40)) mei.down = true; }
    else if (blocked) this.hop(mei, M, 'right');
    else if (!plugged) { mei.down = true; if (Math.abs(M.x - 4660) > 70) mei[M.x < 4660 ? 'right' : 'left'] = true; else mei.act = true; }
    else if (gate && X.x > bear.x) { mei.right = M.x < done; mei.down = M.x < bear.x + 60; }
    else {
      mei.down = true;
      if (Math.abs(M.x - 5430) > 30) mei[M.x < 5430 ? 'right' : 'left'] = true;
      else if (barrel.x > 4250 && bear.task === 'post' && bear.meowDeaf <= 0 && M.meowCooldown <= 0) mei.act = this.pulse;
    }
    // 阿秀：举竹槽，然后躲在木桶后面推
    if (X.x > bear.x) { this.walk(xiu, X, gate ? done : 5330, 40); return; }
    if (!plugged) { if (this.walk(xiu, X, 4070, 35)) xiu.act = true; return; }
    const listening = bear.facing === 1 && bear.task === 'listen', onFloor = X.y > 895, behind = onFloor && X.x < barrel.x - 60;
    // 推到跟前了：熊一转身，就翻过木桶冲过去
    if (listening && barrel.x > 4840 && (bear.left > 1.55 || !behind)) { if (X.x < barrel.x + 60) this.hop(xiu, X, 'right'); else xiu.right = true; return; }
    if (barrel.x < 3720 && !behind) { // 木桶在左边墙角：从右边抓住往外拉
      if (X.x > barrel.x + 100) xiu.left = true; else if (X.x < barrel.x + 80) this.hop(xiu, X, 'right'); else { xiu.act = true; xiu.right = true; }
      return;
    }
    if (!behind) { if (onFloor && X.x > barrel.x + 170) xiu.left = true; else if (X.x > barrel.x + 60) this.hop(xiu, X, 'left'); else xiu.left = true; return; }
    xiu.down = true;
    // 熊没看这边就推；看着的时候，趁它还没起疑一点点挪
    if (listening ? barrel.x < 4920 : barrel.x < 4940 && bear.suspicion < 18) xiu.right = true;
  }

  private face(xiu: PlayerInput, mei: PlayerInput): void {
    const { players: [X, M] } = this.s, bear = this.s.bear!;
    // 细妹：抹灰，绕到右边叫，叫完走开
    if (!M.sooted) { if (this.walk(mei, M, M.x > 6500 ? 7200 : 5780, 45)) mei.ability = this.pulse; }
    else if (M.x < 6130) { // 等熊转过去，再跳过矮墙
      if (M.x < 5920) { mei.right = true; mei.down = true; }
      else if (M.x > 5975 || (bear.facing === 1 && bear.x > 6400)) this.hop(mei, M, 'right'); else mei.down = true;
    } else {
      mei.down = true;
      const go = (x: number) => { if (Math.abs(M.x - x) > 25) mei[M.x < x ? 'right' : 'left'] = true; else return true; return false; };
      const ready = X.water && X.x > 5940 && X.x < 6040 && bear.task === 'post' && bear.x < M.x - 140 && bear.suspicion < 25;
      if (bear.task === 'listen' || bear.task === 'go') {
        this.meowAt = M.x > 7060 ? 6980 : 7160;
        go(bear.task === 'go' && Math.abs(bear.x - M.x) < 220 ? (M.x > bear.x ? 7300 : 6800) : this.meowAt);
      } else if (go(this.meowAt) && ready && M.meowCooldown <= 0) mei.act = this.pulse;
    }
    // 阿秀：蹲着舀水，熊抬头听时站起来泼
    if (X.x > 6050) { this.walk(xiu, X, 5990); return; } // 跑出去了，翻回矮墙后面
    xiu.down = true;
    if (!X.water) { if (Math.abs(X.x - 5890) > 55) xiu[X.x < 5890 ? 'right' : 'left'] = true; else xiu.act = this.pulse; return; }
    if (X.charge < 0 && Math.abs(X.x - 5985) > 25) { xiu[X.x < 5985 ? 'right' : 'left'] = true; return; }
    if (X.facing < 0) { xiu.right = true; if (X.charge < 0) return; }
    const late = 0.35 + this.lag; // 剩的时间不够水飞过去，就不泼
    if (bear.task === 'listen' && bear.facing === 1 && (X.charge >= 0 || bear.left > 1.1 + late)) { xiu.down = false; this.aim(xiu, X, bear.x, true); }
  }
}
