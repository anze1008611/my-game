import type { Controls, InputKey } from '../core/types';
import { INPUT_KEYS } from '../core/types';
import { keyName } from '../core/input';
import { button, el, setText } from './dom';

const LABEL: Record<InputKey, string> = { left: '左', right: '右', up: '跳', down: '蹲', act: '互动', ability: '能力' };

/** 按键检测：看键盘能不能同时认出两个人的键 */
export function keyTest(scheme: Controls['schemes'][number], held: ReadonlySet<string>, back: () => void, next: () => void): { node: HTMLElement; tick: () => void } {
  const { p1, p2 } = scheme;
  const caps: [string, HTMLElement][] = [];
  const board = (title: string, b: typeof p1) => el('div', '', el('p', '', title), el('div', 'caps', ...INPUT_KEYS.map((k) => {
    const c = el('div', 'cap', el('b', '', keyName(b[k])), el('span', '', LABEL[k]));
    caps.push([b[k], c]);
    return c;
  })));
  // 游戏里真会同时按的几组键
  const combos: [string, string[]][] = [
    ['两人一起跑跳', [p1.right, p1.up, p2.right, p2.up]],
    ['阿秀推桶，细妹蹲走', [p1.right, p1.down, p2.right, p2.down]],
    ['阿秀举竹槽，细妹蹲走互动', [p1.act, p2.right, p2.down, p2.act]],
    ['阿秀瞄准，细妹躲开', [p1.ability, p1.left, p2.left, p2.down, p2.act]],
  ];
  const rows = combos.map(([name, keys]) => {
    const mark = el('span', 'mark', '未测'), now = el('span', 'now');
    return { keys, mark, now, done: false, row: el('div', 'combo', mark, el('span', '', `${name}：`), el('b', '', keys.map(keyName).join(' + ')), now) };
  });
  const verdict = el('p', '', '每一组都要同时按住。四组都打勾，键盘就没问题。');
  const node = el('div', 'menu',
    el('h2', '', '按键检测'), el('p', '', `现在的键位：${scheme.name}。按下的键会变绿。`),
    el('div', 'row', board('阿秀（玩家 1）', p1), board('细妹（玩家 2）', p2)),
    ...rows.map((r) => r.row), verdict,
    el('div', 'row', button('换一套键位', next), button('返回', back, 'main')));
  const tick = () => {
    for (const [code, c] of caps) c.classList.toggle('on', held.has(code));
    for (const r of rows) {
      const on = r.keys.filter((k) => held.has(k));
      if (on.length === r.keys.length) r.done = true;
      r.row.classList.toggle('done', r.done);
      setText(r.mark, r.done ? '✓ 可以' : '未测');
      setText(r.now, !r.done && on.length > 1 ? `认出 ${on.length}/${r.keys.length} 个` : '');
    }
    if (rows.every((r) => r.done)) setText(verdict, '四组都认出来了，这块键盘可以两个人一起玩。');
    else if (rows.some((r) => r.done || r.keys.filter((k) => held.has(k)).length > 1)) setText(verdict, '按住了却不变绿，说明键盘漏键。换一套键位再试，或者接一个手柄给细妹用。');
  };
  return { node, tick };
}
