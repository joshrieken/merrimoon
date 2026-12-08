// Renders the prototype's lake scene (TypecastWeb.Scene at http://localhost:4999, the typecast dev server) one
// top-level group per PNG, transparent, at 320x180, into OUT: the pieces art/src/stillglass.aseprite was cut from.
const { chromium } = require('/Users/facto/.npm/_npx/e41f203b7505f1fb/node_modules/playwright');
const OUT = process.env.OUT || '/tmp/merrimoon-render';
require('fs').mkdirSync(OUT, { recursive: true });
(async () => {
  const b = await chromium.launch();
  const ctx = await b.newContext({ viewport: { width: 320, height: 180 }, deviceScaleFactor: 1, colorScheme: 'dark', bypassCSP: true });
  const p = await ctx.newPage();
  await p.goto('http://localhost:4999/login');
  await p.evaluate((n) => { const f = document.querySelector('form[action$="/dev/sign-in"]'); f.querySelector('input[name=name]').value = n; f.submit(); }, 'Z' + Date.now());
  await p.waitForURL('http://localhost:4999/'); await p.waitForTimeout(1500);
  await p.addStyleTag({ content: `*, *::before, *::after { animation: none !important; transition: none !important; }
    .scene:not(.mini) { position: fixed !important; inset: 0 !important; width: 100vw !important; height: 100vh !important; z-index: 99999; background: transparent !important; }
    html, body { background: transparent !important; }` });
  const names = await p.evaluate(() => {
    document.documentElement.classList.remove('intro', 'descending', 'prelude', 'gated');
    const sc = document.querySelector('svg.scene:not(.mini)');
    sc.style.setProperty('--space-k', '0');
    sc.setAttribute('viewBox', '0 0 320 180');
    sc.setAttribute('preserveAspectRatio', 'none');
    document.querySelectorAll('body *').forEach((el) => { if (!el.contains(sc) && !sc.contains(el)) el.style.visibility = 'hidden'; });
    const list = [];
    const add = (el, pre) => {
      const i = list.length;
      el.dataset.li = i;
      list.push(`${String(i).padStart(2, '0')}_${pre}${(el.getAttribute('class') || el.tagName).split(' ')[0]}`);
    };
    for (const c of sc.children) {
      if (getComputedStyle(c).display === 'none' || c.tagName === 'defs') continue;
      if (c.classList.contains('lake-shore') || c.id === 'lake-shore') { for (const cc of c.children) add(cc, 'shore-'); continue; }
      add(c, '');
    }
    return list;
  });
  for (let i = 0; i < names.length; i++) {
    await p.evaluate((i) => {
      const sc = document.querySelector('svg.scene:not(.mini)');
      sc.style.visibility = 'hidden';
      sc.querySelectorAll('*').forEach((el) => { el.style.visibility = ''; });
      sc.querySelectorAll('[data-li]').forEach((el) => { el.style.visibility = 'hidden'; });
      const t = sc.querySelector(`[data-li="${i}"]`);
      t.style.visibility = 'visible';
      t.querySelectorAll('[data-li]').forEach((el) => { el.style.visibility = 'hidden'; });
    }, i);
    await p.waitForTimeout(60);
    await p.screenshot({ path: `${OUT}/${names[i]}.png`, omitBackground: true });
  }
  console.log(names.join('\n'));
  await b.close();
})();
