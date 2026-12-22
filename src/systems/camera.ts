export const VIEW_W = 1920, VIEW_H = 1080, HALF = VIEW_W / 2;
const clamp = (v: number, a: number, b: number) => Math.max(a, Math.min(b, v));

const INWARD = 120;
export const SPLIT_AT = HALF + 2 * INWARD;

/**
 * 分屏位置。始终是左右两个半屏，左半屏永远跟靠左的人。
 * 两人相距不超过 SPLIT_AT 时，两半的画面正好相接，看起来是一整幅；再远就各自跟人。
 * 拆开后两边都往中间偏一点，多看一点两人之间的地方。公式在 SPLIT_AT 处连续，拆开和合并都不会跳。
 */
export function splitView(ax: number, bx: number, worldW: number): { left: number; right: number; split: number } {
  const l = Math.min(ax, bx), r = Math.max(ax, bx);
  const mid = clamp((l + r) / 2, HALF, worldW - HALF);
  const left = clamp(Math.min(mid - HALF / 2, l + INWARD), HALF / 2, worldW - HALF / 2);
  const right = clamp(Math.max(mid + HALF / 2, r - INWARD), HALF / 2, worldW - HALF / 2);
  return { left, right, split: clamp((right - left - HALF) / 160, 0, 1) };
}
