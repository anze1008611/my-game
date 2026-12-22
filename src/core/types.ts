/** 0 是阿秀（玩家 1），1 是细妹（玩家 2） */
export type Who = 0 | 1;

export interface PlayerInput {
  left: boolean; right: boolean; up: boolean; down: boolean;
  /** 互动键（F / K） */
  act: boolean;
  /** 能力键（G / L） */
  ability: boolean;
}
export type InputKey = keyof PlayerInput;
export const INPUT_KEYS: InputKey[] = ['left', 'right', 'up', 'down', 'act', 'ability'];
export const noInput = (): PlayerInput => ({ left: false, right: false, up: false, down: false, act: false, ability: false });

export interface Rect { x: number; y: number; w: number; h: number }

export interface BodyTuning {
  width: number; height: number; crouchHeight: number;
  runSpeed: number; sneakSpeed: number; jumpHeight: number; pushSpeed: number;
}
export interface Tuning {
  players: { xiu: BodyTuning; mei: BodyTuning; accel: number; gravity: number; coyoteSeconds: number; jumpBufferSeconds: number };
  rescue: { holdSeconds: number; limitSeconds: number; range: number; graceSeconds: number };
  restartSeconds: number;
  water: { gravity: number; liftSpeed: number; minThrow: number; maxThrow: number; chargeSeconds: number; splashRadius: number; noiseSeconds: number };
  ash: { handfuls: number };
  fire: { relightSeconds: number; douseRadius: number };
  bear: {
    width: number; height: number; walkSpeed: number; chaseSpeed: number; relightWalkSpeed: number; sightDark: number;
    seeLit: number; seeDark: number; seeMovingObject: number; closeReach: number; closeFactor: number; listenFactor: number; calmDown: number; suspiciousAt: number; searchAt: number;
    loseSeconds: number; standoffSeconds: number; gloatSeconds: number; catchReach: number; listenSeconds: number; ignoreMeowSeconds: number;
    sniffSeconds: number; sniffRadius: number; sniffRate: number; wipeSeconds: number; peekSeconds: number;
  };
  meowCooldownSeconds: number;
  hitsToWin: number;
}

export interface BearSpec {
  post: number; facing: -1 | 1; patrol?: [number, number];
  /** 平时活动范围 */ bounds: [number, number];
  /** 追赶时的范围 */ chase: [number, number];
  /** 守着位置不走开，只有火灭了才离开 */ stayPut?: boolean;
  /** 听见猫叫只转身听这么多秒，不走过去 */ listen?: number;
  /** 在黑影里能看多远，不写就用 tuning.json 的 */ sight?: number;
}
export interface PushableSpec { id: string; x: number; w: number; h: number; sootable?: boolean }
export interface Zone {
  id: string; from: number; to: number; spawn: [number, number];
  exit?: [number, number]; gate?: { x: number; w: number };
  pots?: number[]; jars?: number[]; pushables?: PushableSpec[];
  latch?: { x: number; y: number; hold: number };
  inner?: Rect; fire?: { x: number; light: [number, number] };
  rope?: { x: number; hold: number };
  trough?: { handle: number; wet: [number, number] };
  plug?: { x: number; hold: number };
  bear?: BearSpec;
}
export interface Level {
  width: number; floorY: number;
  solids: (Rect & { cover?: boolean })[];
  zones: Zone[];
}

export interface Text { zh: string; en: string }
export interface Line extends Text { who: 'xiu' | 'mei' | 'bear' | 'both' }
export interface Story {
  title: Text;
  names: { xiu: Text; mei: Text; bear: Text };
  zones: Record<string, { objective: Text; hint: Text }>;
  lines: Record<string, Line>;
  end: Text;
}
export type Binding = Record<InputKey, string>;
export interface Controls { schemes: { name: string; p1: Binding; p2: Binding }[] }
export interface GameData { tuning: Tuning; level: Level; story: Story; controls: Controls }
