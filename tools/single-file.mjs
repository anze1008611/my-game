// 把构建好的游戏合成一个网页文件，双击就能玩，不需要装任何东西。
// 用法：npm run single，结果在 release 文件夹。
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';

const read = (p) => readFileSync(new URL(`../dist/${p}`, import.meta.url), 'utf8');
const safe = (s) => s.replace(/<\/(script|style)/gi, '<\\/$1');
let html = read('index.html');
let css = '', js = '';
html = html.replace(/<link rel="stylesheet"[^>]*href="\.\/([^"]+)"[^>]*>/g, (_, p) => { css += read(p); return ''; });
html = html.replace(/<script type="module"[^>]*src="\.\/([^"]+)"[^>]*><\/script>/g, (_, p) => { js += read(p); return ''; });
if (!css || !js) throw new Error('没有在 dist/index.html 里找到样式或脚本，先运行 npm run build。');
const data = { tuning: 'data/tuning.json', controls: 'data/controls.json', story: 'data/story.json', level: 'data/levels/ch2.json' };
const blocks = Object.entries(data).map(([k, p]) => `<script type="application/json" id="data-${k}">${safe(read(p))}</script>`).join('\n');
// 用函数替换，避免代码里的 $ 被当成特殊符号
html = html.replace('</head>', () => `<style>${safe(css)}</style>\n</head>`).replace('</body>', () => `${blocks}\n<script type="module">${safe(js)}</script>\n</body>`);
const out = new URL('../release/xiongjiapo-greybox.html', import.meta.url);
mkdirSync(new URL('.', out), { recursive: true });
writeFileSync(out, html);
console.log(`已生成 ${out.pathname}（${(html.length / 1024 / 1024).toFixed(1)} MB）`);
