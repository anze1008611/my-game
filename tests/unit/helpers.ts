import level from '../../public/data/levels/ch2.json';
import tuning from '../../public/data/tuning.json';
import { Ch2Sim } from '../../src/chapters/ch2';
import { noInput, type Level, type PlayerInput, type Tuning } from '../../src/core/types';

export const T = tuning as unknown as Tuning;
export const L = level as unknown as Level;
export const make = (zone = 0) => new Ch2Sim(structuredClone(L), structuredClone(T), zone);
export const keys = (...k: (keyof PlayerInput)[]): PlayerInput => Object.assign(noInput(), Object.fromEntries(k.map((x) => [x, true])));
export const run = (s: Ch2Sim, seconds: number, a = noInput(), b = noInput()) => { for (let i = 0; i < Math.round(seconds * 60); i++) s.step([a, b]); };
export const says = (s: Ch2Sim) => s.events.flatMap((e) => ('say' in e ? [e.say] : []));
export const put = (s: Ch2Sim, who: 0 | 1, x: number) => { const p = s.players[who]; p.x = p.px = x; p.y = p.py = s.level.floorY; p.vx = 0; };
