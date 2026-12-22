// 真浏览器、真按键的实测：同时按两个人的键，从标题一直玩到结尾。
// 用法：npm run e2e（会先构建）。截图放在 tests/e2e/out。
import { createRequire } from 'node:module';
import { mkdirSync } from 'node:fs';
import { createServer, preview } from 'vite';

const require = createRequire(import.meta.url);
const { chromium } = require('playwright');
const OUT = new URL('./out/', import.meta.url).pathname;
mkdirSync(OUT, { recursive: true });

const tools = await createServer({ server: { middlewareMode: true, hmr: false, ws: false }, appType: 'custom', logLevel: 'error' });
const { CoopBot } = await tools.ssrLoadModule('/tests/bots/ch2.ts');
const { schemes } = (await tools.ssrLoadModule('/public/data/controls.json')).default;
const site = await preview({ preview: { port: 4179, strictPort: false }, logLevel: 'error' });
const url = site.resolvedUrls.local[0];

const browser = await chromium.launch();
const results = [], errors = [];
const check = (name, ok, more = '') => { results.push(ok); console.log(`${ok ? '通过' : '失败'}  ${name}${more ? `（${more}）` : ''}`); };
const only = process.argv[2];

async function open(viewport = { width: 1280, height: 720 }) {
  const page = await browser.newPage({ viewport });
  page.on('console', (m) => { if ((m.type() === 'error' || m.type() === 'warning') && !/GPU stall due to ReadPixels/.test(m.text())) errors.push(m.text()); });
  page.on('pageerror', (e) => errors.push(String(e)));
  await page.goto(url);
  await page.waitForFunction(() => window.__xjp);
  return page;
}
const peek = (page) => page.evaluate(() => window.__xjp.peek());

/** 按状态的变化真的按下、松开键盘 */
function typist(page, scheme) {
  const down = new Set();
  return async ([a, b]) => {
    const want = new Set();
    for (const [i, m] of [[a, scheme.p1], [b, scheme.p2]]) for (const k of Object.keys(m)) if (i[k]) want.add(m[k]);
    for (const c of [...down]) if (!want.has(c)) { down.delete(c); await page.keyboard.up(c); }
    for (const c of want) if (!down.has(c)) { down.add(c); await page.keyboard.down(c); }
    return down.size;
  };
}

async function full() {
  const page = await open(), press = typist(page, schemes[0]), bot = new CoopBot();
  await page.screenshot({ path: `${OUT}1-标题.png` });
  await page.keyboard.press('Enter');
  const shots = new Set(), t0 = Date.now();
  const shot = async (name) => { if (!shots.has(name)) { shots.add(name); await page.screenshot({ path: `${OUT}${name}.png` }); } };
  let s, most = 0, merged = 0, maxSplit = 0, loops = 0;
  const fps = [];
  while (Date.now() - t0 < 280000) {
    s = await peek(page);
    if (s.screen === 'end') break;
    if (s.screen === 'play') most = Math.max(most, await press(bot.next(s)));
    loops++;
    if (loops % 20 === 0) fps.push(s.perf.fps);
    if (maxSplit > 0.3 && s.split === 0) merged++; // 拆开过，又合上了
    maxSplit = Math.max(maxSplit, s.split);
    const [X, M] = s.players;
    if (s.zoneId === 'intro' && s.time > 2) await shot('2-第1段-推箱子');
    if (s.zoneId === 'fire' && X.charge > 0.3) await shot('3-第2段-瞄准泼水');
    if (s.zoneId === 'fire' && !s.fireOn && M.x > 2600) await shot('4-第2段-火灭了');
    if (s.zoneId === 'trough' && s.troughHeld && M.x > 4150) await shot('5-第3段-举竹槽');
    if (s.zoneId === 'trough' && s.plugged && M.x > 5300) await shot('6-第3段-分屏');
    if (s.zoneId === 'trough' && s.bear?.task === 'listen' && X.x > 4900) await shot('7-第3段-冲过去');
    if (s.zoneId === 'face' && s.bear?.task === 'listen') await shot('8-第4段-熊抬头听');
    if (s.hits === 1) await shot('9-第4段-泼中');
  }
  await page.waitForTimeout(300);
  await page.screenshot({ path: `${OUT}10-结尾.png` });
  check('两人的键同时按，从标题玩到结尾', s.screen === 'end', `${((Date.now() - t0) / 1000).toFixed(0)} 秒，停在 ${s.zoneId}，最多同时按着 ${most} 个键`);
  check('走远时分屏，走近时合并', maxSplit > 0.3 && merged > 0, `缝线最多展开 ${(maxSplit * 100).toFixed(0)}%`);
  for (const z of s.stats) console.log(`      ${z.id}：${z.seconds.toFixed(1)} 秒，被兜 ${z.catches}，救人 ${z.rescues}，重来 ${z.restarts}`);
  fps.sort((a, b) => a - b);
  console.log(`      云端没有显卡，帧率中位数 ${fps[fps.length >> 1]?.toFixed(0)}；逻辑每帧 ${s.perf.simMs.toFixed(2)} 毫秒`);
  await page.close();
}

async function screens() {
  const page = await open();
  // 按键检测
  await page.getByRole('button', { name: '按键检测' }).click();
  const [p1, p2] = [schemes[0].p1, schemes[0].p2];
  for (const combo of [[p1.right, p1.up, p2.right, p2.up], [p1.right, p1.down, p2.right, p2.down], [p1.act, p2.right, p2.down, p2.act], [p1.ability, p1.left, p2.left, p2.down, p2.act]]) {
    for (const k of combo) await page.keyboard.down(k);
    await page.waitForTimeout(250);
    if (combo.length === 5) await page.screenshot({ path: `${OUT}11-按键检测.png` });
    for (const k of combo) await page.keyboard.up(k);
  }
  await page.waitForTimeout(200);
  check('按键检测：四组同时按都能认出', (await page.locator('.combo.done').count()) === 4);
  await page.getByRole('button', { name: '返回' }).click();

  // 单人练习：阿秀举着竹槽，Tab 换细妹走过去
  await page.getByRole('button', { name: '一个人练习' }).click();
  await page.keyboard.down('KeyD'); await page.waitForTimeout(500);
  const a = await peek(page);
  await page.keyboard.press('Tab'); await page.keyboard.up('KeyD'); await page.waitForTimeout(500);
  const b = await peek(page);
  await page.keyboard.down('KeyA'); await page.waitForTimeout(400); await page.keyboard.up('KeyA');
  const c = await peek(page);
  check('单人练习：Tab 换人后，阿秀接着走，细妹听新的键', b.players[0].x > a.players[0].x + 20 && c.players[1].x < b.players[1].x - 20);
  await page.screenshot({ path: `${OUT}12-单人练习.png` });

  // 切到别的窗口
  await page.keyboard.down('KeyD');
  await page.evaluate(() => window.dispatchEvent(new Event('blur')));
  await page.waitForTimeout(200);
  const d = await peek(page);
  await page.screenshot({ path: `${OUT}13-暂停.png` });
  await page.getByRole('button', { name: '继续' }).click();
  await page.keyboard.up('KeyD');
  await page.waitForTimeout(200);
  check('切到别的窗口会自动暂停，回来能继续', d.screen === 'pause' && (await peek(page)).screen === 'play');

  // 从某一段开始，提示和帧率面板
  await page.keyboard.press('Escape'); await page.getByRole('button', { name: '回到标题' }).click();
  await page.getByRole('button', { name: /3 竹槽/ }).click();
  await page.keyboard.press('KeyH'); await page.keyboard.press('F3'); await page.waitForTimeout(1200);
  await page.screenshot({ path: `${OUT}14-提示和帧率.png` });
  const boxes = await page.evaluate(() => [...document.querySelectorAll('.goal,.keys,.f3,.sub')].filter((e) => !e.hidden).map((e) => { const r = e.getBoundingClientRect(); return { c: e.className, l: r.left, t: r.top, r: r.right, b: r.bottom }; }));
  const hit = boxes.flatMap((x, i) => boxes.slice(i + 1).filter((y) => x.l < y.r && y.l < x.r && x.t < y.b && y.t < x.b).map((y) => `${x.c}×${y.c}`));
  check('提示、键位、帧率面板互不遮挡，也没出屏幕', hit.length === 0 && boxes.every((q) => q.l >= 0 && q.r <= 1280 && q.t >= 0 && q.b <= 720), hit.join('、'));

  // 走到熊面前被兜住，同伴救
  await page.keyboard.press('Escape'); await page.getByRole('button', { name: '回到标题' }).click();
  await page.getByRole('button', { name: /4 洗熊脸/ }).click();
  await page.keyboard.down('ArrowRight'); await page.keyboard.down('KeyD');
  let caught = false;
  for (let i = 0; i < 80 && !caught; i++) {
    const s = await peek(page);
    if (s.players[0].x > 5850) await page.keyboard.up('KeyD');
    if (s.players[1].x > 5930) await page.keyboard.down('ArrowUp');
    caught = s.players[1].bundled;
    await page.waitForTimeout(40);
  }
  await page.keyboard.up('ArrowRight'); await page.keyboard.up('ArrowUp');
  await page.screenshot({ path: `${OUT}15-被兜住.png` });
  let saved = false, goal = 0;
  for (let i = 0; i < 140 && caught && !saved; i++) {
    const s = await peek(page), [X, M] = s.players;
    if (Math.abs(X.x - M.x) > 70) { await page.keyboard.down('KeyD'); if (X.x > 5930 && X.x < 6100 && i % 4 === 0) await page.keyboard.press('KeyW', { delay: 260 }); } else { await page.keyboard.up('KeyD'); await page.keyboard.down('KeyF'); }
    saved = s.stats[3].rescues > 0; goal = s.stats[3].restarts;
    await page.waitForTimeout(30);
  }
  await page.keyboard.up('KeyF'); await page.keyboard.up('KeyD');
  check('被兜住后，同伴按住互动能救出来', caught && saved, `重来 ${goal} 次`);
  await page.close();
}

async function broken() {
  const page = await browser.newPage();
  await page.route('**/data/tuning.json', (r) => r.fulfill({ body: '{ "players": { "xiu": 1 "mei": 2 } }', contentType: 'application/json' }));
  await page.goto(url);
  await page.waitForSelector('.error');
  const text = await page.locator('.error').innerText();
  check('tuning.json 改坏了，页面会说清楚是哪个文件哪一行', /tuning\.json 第 1 行/.test(text), text.split('\n').pop());
  await page.screenshot({ path: `${OUT}16-数据写错.png` });
  await page.close();
}

async function single() {
  const page = await browser.newPage({ viewport: { width: 1366, height: 768 } });
  page.on('pageerror', (e) => errors.push(String(e)));
  await page.goto(new URL('../../release/xiongjiapo-greybox.html', import.meta.url).href);
  await page.waitForFunction(() => window.__xjp);
  await page.getByRole('button', { name: '两人开始' }).click();
  await page.keyboard.down('KeyD'); await page.waitForTimeout(800); await page.keyboard.up('KeyD');
  const s = await peek(page);
  check('单文件版双击打开就能玩', s.screen === 'play' && s.players[0].x > 260);
  await page.close();
}

const parts = { full, screens, broken, single };
await Promise.all(Object.entries(parts).filter(([k]) => !only || k === only).map(([, f]) => f().catch((e) => check('脚本出错', false, String(e).slice(0, 400)))));
check('控制台没有报错和警告', errors.length === 0, [...new Set(errors)].slice(0, 4).join(' | '));
await browser.close(); await site.close(); await tools.close();
process.exit(results.every(Boolean) ? 0 : 1);
