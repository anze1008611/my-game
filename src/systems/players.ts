import type { BodyTuning, PlayerInput, Rect, Tuning, Who } from '../core/types';
import { noInput } from '../core/types';
import { STEP } from '../core/clock';
import { fits, sweepX, sweepY } from './physics';

export interface Player {
  who: Who;
  /** x 是中心，y 是脚底 */
  x: number; y: number; px: number; py: number;
  vx: number; vy: number; h: number;
  facing: -1 | 1; grounded: boolean; crouch: boolean;
  coyote: number; buffer: number;
  bundled: boolean; bundleLeft: number; grace: number;
  /** 水瓢里有没有水（阿秀） */ water: boolean;
  /** 蓄力 0–1，-1 表示没在瞄准 */ charge: number;
  /** 身上有灰、手里还有几把灰（细妹） */ sooted: boolean; ash: number;
  meowCooldown: number;
  /** 正在按住互动的对象和进度 */ target: string; progress: number;
  hidden: boolean;
  prev: PlayerInput;
}

export function makePlayer(who: Who, x: number, y: number, body: BodyTuning): Player {
  return {
    who, x, y, px: x, py: y, vx: 0, vy: 0, h: body.height, facing: 1, grounded: true, crouch: false,
    coyote: 0, buffer: 0, bundled: false, bundleLeft: 0, grace: 0, water: false, charge: -1,
    sooted: false, ash: 0, meowCooldown: 0, target: '', progress: 0, hidden: false, prev: noInput(),
  };
}

export const rectOf = (p: Player, body: BodyTuning, h = p.h): Rect => ({ x: p.x - body.width / 2, y: p.y - h, w: body.width, h });

export interface MoveOptions {
  /** 站着不动（举竹槽、拉绳时） */ locked: boolean;
  /** 正在推拉物件时由外部决定横向速度 */ forcedVx?: number;
  canJump: boolean;
}

export function movePlayer(p: Player, input: PlayerInput, body: BodyTuning, t: Tuning['players'], solids: Rect[], o: MoveOptions): void {
  p.px = p.x; p.py = p.y;

  // 蹲：头顶有东西时站不起来
  const wantCrouch = input.down && p.grounded && !p.bundled;
  if (wantCrouch) { p.crouch = true; p.h = body.crouchHeight; }
  else if (p.crouch && fits(rectOf(p, body, body.height), solids)) { p.crouch = false; p.h = body.height; }

  const dir = o.locked ? 0 : (input.right ? 1 : 0) - (input.left ? 1 : 0);
  if (o.forcedVx !== undefined) p.vx = o.forcedVx;
  else {
    const goal = dir * (p.crouch ? body.sneakSpeed : body.runSpeed);
    const change = t.accel * STEP;
    p.vx += Math.max(-change, Math.min(change, goal - p.vx));
    if (dir !== 0) p.facing = dir as -1 | 1;
  }

  p.coyote = p.grounded ? t.coyoteSeconds : Math.max(0, p.coyote - STEP);
  p.buffer = input.up && !p.prev.up ? t.jumpBufferSeconds : Math.max(0, p.buffer - STEP);
  if (p.buffer > 0 && p.coyote > 0 && o.canJump && !o.locked && !p.crouch) {
    p.vy = -Math.sqrt(2 * t.gravity * body.jumpHeight);
    p.buffer = 0; p.coyote = 0; p.grounded = false;
  }
  // 松开跳键就早点落下，方便小跳
  const g = p.vy < 0 && !input.up ? t.gravity * 2.2 : t.gravity;
  p.vy = Math.min(1500, p.vy + g * STEP);

  const wanted = p.vx * STEP;
  const moved = sweepX(rectOf(p, body), wanted, solids);
  p.x += moved;
  if (Math.abs(moved - wanted) > 1e-6) p.vx = 0;
  const v = sweepY(rectOf(p, body), p.vy * STEP, solids);
  p.y += v.dy;
  p.grounded = v.landed;
  if (v.landed || v.bumped) p.vy = 0;
}
