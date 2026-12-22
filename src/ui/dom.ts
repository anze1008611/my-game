type Child = Node | string | null | undefined | false;
/** 造一个网页元素 */
export function el<K extends keyof HTMLElementTagNameMap>(tag: K, cls = '', ...children: Child[]): HTMLElementTagNameMap[K] {
  const e = document.createElement(tag);
  if (cls) e.className = cls;
  for (const c of children) if (c) e.append(c);
  return e;
}
export function button(text: string, onClick: () => void, cls = ''): HTMLButtonElement {
  const b = el('button', cls, text);
  b.type = 'button';
  b.addEventListener('click', onClick);
  return b;
}
/** 内容没变就不碰网页，省时间 */
export function setText(e: HTMLElement, s: string): void { if (e.textContent !== s) e.textContent = s; }
