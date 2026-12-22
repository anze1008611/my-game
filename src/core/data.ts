import type { Controls, GameData, Level, Story, Tuning } from './types';

/** 读数据时出的错，message 直接给玩家看 */
export class DataError extends Error {}

type Shape = 'number' | 'string' | { [k: string]: Shape };
const nums = (s: string): Shape => Object.fromEntries(s.split(' ').map((k) => [k, 'number' as const]));
const BODY = nums('width height crouchHeight runSpeed sneakSpeed jumpHeight pushSpeed');
const TUNING: Shape = {
  players: { xiu: BODY, mei: BODY, ...(nums('accel gravity coyoteSeconds jumpBufferSeconds') as object) },
  rescue: nums('holdSeconds limitSeconds range graceSeconds'), restartSeconds: 'number',
  water: nums('gravity liftSpeed minThrow maxThrow chargeSeconds splashRadius noiseSeconds'),
  ash: nums('handfuls'), fire: nums('relightSeconds douseRadius'),
  bear: nums('width height walkSpeed chaseSpeed relightWalkSpeed sightDark seeLit seeDark seeMovingObject closeReach closeFactor listenFactor calmDown suspiciousAt searchAt loseSeconds standoffSeconds gloatSeconds catchReach listenSeconds ignoreMeowSeconds sniffSeconds sniffRadius sniffRate wipeSeconds peekSeconds'),
  meowCooldownSeconds: 'number', hitsToWin: 'number',
};
const TEXT: Shape = { zh: 'string', en: 'string' };
const KEYS: Shape = Object.fromEntries('left right up down act ability'.split(' ').map((k) => [k, 'string' as const]));
const LINES = 'fireOut fireBack ropeDone meow listen suspicious search chase lost giveUp caught rescued washed plugDone barrelWalks blocked hit1 hit2 hit3'.split(' ');

function check(file: string, v: unknown, shape: Shape, path = ''): void {
  const at = path || '最外层';
  if (typeof shape === 'string') {
    if (typeof v !== shape || (shape === 'number' && !Number.isFinite(v))) {
      const want = shape === 'number' ? '数字' : '带引号的文字';
      throw new DataError(v === undefined ? `${file} 里缺少“${at}”，应该是${want}。` : `${file} 里的“${at}”应该是${want}，现在是 ${JSON.stringify(v)}。`);
    }
    return;
  }
  if (typeof v !== 'object' || v === null || Array.isArray(v)) throw new DataError(`${file} 里缺少“${at}”这一组。`);
  for (const k of Object.keys(shape)) check(file, (v as Record<string, unknown>)[k], shape[k], path ? `${path}.${k}` : k);
}

export function parse(file: string, text: string): unknown {
  try { return JSON.parse(text); } catch (e) {
    const m = String(e);
    const lc = /line (\d+) column (\d+)/.exec(m), pos = /position (\d+)/.exec(m);
    const line = lc ? +lc[1] : pos ? text.slice(0, +pos[1]).split('\n').length : text.split('\n').length;
    throw new DataError(`${file} 第 ${line} 行附近格式不对。常见原因：少了逗号、多了逗号，或引号、括号没有成对。`);
  }
}

export function build(files: Record<'tuning' | 'controls' | 'story' | 'level', { name: string; text: string }>): GameData {
  const get = (k: keyof typeof files) => parse(files[k].name, files[k].text);
  const tuning = get('tuning'), controls = get('controls') as Controls, story = get('story') as Story, level = get('level') as Level;
  check(files.tuning.name, tuning, TUNING);
  check(files.level.name, level, nums('width floorY'));
  if (!Array.isArray(level.zones) || level.zones.length === 0) throw new DataError(`${files.level.name} 里缺少“zones”（每一关的列表）。`);
  if (!Array.isArray(controls.schemes) || controls.schemes.length === 0) throw new DataError(`${files.controls.name} 里缺少“schemes”（键位方案的列表）。`);
  controls.schemes.forEach((s, i) => check(files.controls.name, s, { name: 'string', p1: KEYS, p2: KEYS }, `第 ${i + 1} 套键位`));
  check(files.story.name, story, {
    title: TEXT, end: TEXT, names: { xiu: TEXT, mei: TEXT, bear: TEXT },
    zones: Object.fromEntries(level.zones.map((z) => [z.id, { objective: TEXT, hint: TEXT }])),
    lines: Object.fromEntries(LINES.map((k) => [k, { who: 'string', zh: 'string', en: 'string' }])),
  });
  return { tuning: tuning as Tuning, controls, story, level };
}

const FILES = { tuning: 'data/tuning.json', controls: 'data/controls.json', story: 'data/story.json', level: 'data/levels/ch2.json' } as const;

/** 单文件版把数据写在网页里，平时从 data 文件夹读取 */
export async function loadData(): Promise<GameData> {
  const read = async (key: keyof typeof FILES) => {
    const name = FILES[key], inline = document.getElementById(`data-${key}`)?.textContent;
    if (inline) return { name, text: inline };
    let res: Response;
    try { res = await fetch(name, { cache: 'no-cache' }); } catch { throw new DataError(`读不到 ${name}。请检查网络，或者确认是用 npm run dev 打开的。`); }
    if (!res.ok) throw new DataError(`读不到 ${name}（${res.status}）。文件是不是改名或移走了？`);
    return { name, text: await res.text() };
  };
  const [tuning, controls, story, level] = await Promise.all((['tuning', 'controls', 'story', 'level'] as const).map(read));
  return build({ tuning, controls, story, level });
}
