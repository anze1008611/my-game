export const STEP = 1 / 60;

/** 固定步长：不管画面多少帧，逻辑永远每秒 60 步。卡顿太久就丢掉多余的时间，不快进。 */
export class FixedClock {
  private left = 0;
  constructor(private readonly maxSteps = 8) {}

  /** 传入距上一帧的毫秒数，返回这一帧要走几步 */
  advance(ms: number): number {
    this.left += Math.max(0, ms) / 1000;
    let steps = Math.floor(this.left / STEP + 1e-6);
    this.left = Math.max(0, this.left - steps * STEP);
    if (steps > this.maxSteps) { steps = this.maxSteps; this.left = 0; }
    return steps;
  }
  /** 0–1，画面在两步之间的位置，用来让高刷新率屏幕更顺 */
  get alpha(): number { return Math.min(1, this.left / STEP); }
  reset(): void { this.left = 0; }
}
