import type { Ch2Sim } from '../chapters/ch2';
import type { Controls, Story, Who } from '../core/types';
import { keyName } from '../core/input';
import { el, setText } from './dom';

export type Lang = 'zh' | 'en';

/** 游戏中的界面：目标、提示、字幕、键位、帧率 */
export class Hud {
  readonly node = el('div');
  private seam = el('div', 'seam');
  private goal = el('b'); private hint = el('div', 'hint'); private more = el('small');
  private legends = [el('div', 'keys xiu'), el('div', 'keys mei')];
  private sub = el('div', 'sub');
  private fail = el('div', 'fail', '被兜走了……从检查点重来');
  private f3 = el('div', 'f3');
  private subUntil = 0;
  showHint = false; showF3 = false;

  constructor(private story: Story) {
    this.node.append(this.seam, el('div', 'goal', this.goal, this.hint, this.more), ...this.legends, this.sub, this.fail, this.f3);
    this.sub.hidden = true;
  }

  say(key: string, lang: Lang, now: number): void {
    const l = this.story.lines[key];
    if (!l) return;
    const name = l.who === 'both' ? '' : `${this.story.names[l.who][lang]}：`;
    this.sub.replaceChildren(el('span', l.who, name), l[lang]);
    this.sub.hidden = false;
    this.subUntil = now + 2600;
  }
  clearSay(): void { this.sub.hidden = true; }

  update(sim: Ch2Sim, o: { lang: Lang; scheme: Controls['schemes'][number]; active: Who | null; split: number; now: number; perf: string }): void {
    const z = this.story.zones[sim.z.id];
    setText(this.goal, z.objective[o.lang]);
    this.hint.hidden = !this.showHint;
    if (this.showHint) setText(this.hint, z.hint[o.lang]);
    const tries = sim.stats[sim.zone].restarts;
    setText(this.more, `第 ${sim.zone + 1} / ${sim.level.zones.length} 段　H ${this.showHint ? '收起提示' : tries >= 2 ? '看提示（卡住了就按它）' : '看提示'}　Esc 暂停${sim.z.id === 'face' ? `　已泼中 ${sim.hits} / ${sim.t.hitsToWin}` : ''}`);
    this.seam.style.opacity = String(o.split);
    ([0, 1] as const).forEach((w) => {
      const b = w ? o.scheme.p2 : o.scheme.p1, n = keyName;
      const what = w ? ['学猫叫、互动', '抹灰'] : ['舀水、抓箱子、互动', '按住瞄准，松开泼水'];
      const state = o.active === null ? '' : o.active === w ? '（正在操作，Tab 换人）' : '（保持动作）';
      setText(this.legends[w], `${w ? '细妹' : '阿秀'}${state}　${n(b.left)} ${n(b.right)} 走　${n(b.up)} 跳　${n(b.down)} 蹲　${n(b.act)} ${what[0]}　${n(b.ability)} ${what[1]}`);
      this.legends[w].classList.toggle('off', o.active !== null && o.active !== w);
    });
    if (o.now > this.subUntil) this.sub.hidden = true;
    this.fail.hidden = sim.phase !== 'failed';
    this.f3.hidden = !this.showF3;
    if (this.showF3) {
      const s = sim.stats[sim.zone];
      setText(this.f3, `${o.perf}\n本段 ${s.seconds.toFixed(0)} 秒  被兜 ${s.catches}  救人 ${s.rescues}  重来 ${s.restarts}\n最长没按键  阿秀 ${s.longestIdle[0].toFixed(1)} 秒  细妹 ${s.longestIdle[1].toFixed(1)} 秒\n分屏 ${o.split > 0 ? '分开' : '合并'}  熊 ${sim.bear ? `${sim.mood()} ${sim.bear.suspicion.toFixed(0)}` : '不在'}`);
    }
  }
}
