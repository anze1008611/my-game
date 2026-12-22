import type { Rect } from '../core/types';

export const overlap = (a: Rect, b: Rect): boolean =>
  a.x < b.x + b.w && a.x + a.w > b.x && a.y < b.y + b.h && a.y + a.h > b.y;

const EPS = 1e-4;

/** 横向移动，碰到实体就停在边上。返回实际移动量。 */
export function sweepX(r: Rect, dx: number, solids: Rect[]): number {
  let to = r.x + dx;
  for (const s of solids) {
    if (r.y >= s.y + s.h - EPS || r.y + r.h <= s.y + EPS) continue;
    if (dx > 0 && r.x + r.w <= s.x + EPS && to + r.w > s.x) to = Math.min(to, s.x - r.w);
    if (dx < 0 && r.x >= s.x + s.w - EPS && to < s.x + s.w) to = Math.max(to, s.x + s.w);
  }
  return to - r.x;
}

/** 纵向移动，返回实际移动量和是否落地、撞头。 */
export function sweepY(r: Rect, dy: number, solids: Rect[]): { dy: number; landed: boolean; bumped: boolean } {
  let to = r.y + dy, landed = false, bumped = false;
  for (const s of solids) {
    if (r.x >= s.x + s.w - EPS || r.x + r.w <= s.x + EPS) continue;
    if (dy >= 0 && r.y + r.h <= s.y + EPS && to + r.h >= s.y) { to = Math.min(to, s.y - r.h); landed = true; }
    if (dy < 0 && r.y >= s.y + s.h - EPS && to < s.y + s.h) { to = Math.max(to, s.y + s.h); bumped = true; }
  }
  return { dy: to - r.y, landed, bumped };
}

export const fits = (r: Rect, solids: Rect[]): boolean =>
  !solids.some((s) => overlap({ x: r.x + EPS, y: r.y + EPS, w: r.w - 2 * EPS, h: r.h - 2 * EPS }, s));

/** 线段是否穿过方块（判断视线有没有被挡住） */
export function segmentHits(x0: number, y0: number, x1: number, y1: number, r: Rect): boolean {
  let t0 = 0, t1 = 1;
  const dx = x1 - x0, dy = y1 - y0;
  for (const [p, q] of [[-dx, x0 - r.x], [dx, r.x + r.w - x0], [-dy, y0 - r.y], [dy, r.y + r.h - y0]] as const) {
    if (p === 0) { if (q < 0) return false; continue; }
    const t = q / p;
    if (p < 0) t0 = Math.max(t0, t); else t1 = Math.min(t1, t);
    if (t0 > t1) return false;
  }
  return true;
}
