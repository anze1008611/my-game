/** 帧率统计：最近 1 秒的平均，和最近 10 秒里最慢的 1% */
export class Perf {
  private frames: number[] = [];
  private last = 0;
  simMs = 0;
  mark(now: number): void {
    if (this.last) { this.frames.push(now - this.last); if (this.frames.length > 1440) this.frames.shift(); }
    this.last = now;
  }
  skip(): void { this.last = 0; }
  read(): { fps: number; low: number } {
    const recent = (ms: number) => { const out: number[] = []; let sum = 0; for (let i = this.frames.length - 1; i >= 0 && sum < ms; i--) { out.push(this.frames[i]); sum += this.frames[i]; } return out; };
    const avg = (a: number[]) => (a.length ? 1000 / (a.reduce((x, y) => x + y, 0) / a.length) : 0);
    const slow = recent(10000).sort((a, b) => b - a);
    return { fps: avg(recent(1000)), low: avg(slow.slice(0, Math.max(1, Math.ceil(slow.length / 100)))) };
  }
}
