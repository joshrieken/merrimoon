// The opening's big ark at 5 px a unit, crisp (art/src/opening_ark.aseprite; its name was then lettered by hand).
// Renders the opening's art from the prototype's scene (TypecastWeb.Scene), each part on its own, transparent.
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
  // Only the scene, filling the page, nothing moving.
  await p.addStyleTag({ content: `*, *::before, *::after { animation: none !important; transition: none !important; }
    body > *:not(:has(.scene:not(.mini))) { display: none !important; }
    .scene:not(.mini) { position: fixed !important; inset: 0 !important; width: 100vw !important; height: 100vh !important; z-index: 99999; background: transparent !important; }
    html, body { background: transparent !important; }` });
  const info = {};
  const shot = async (name, w, h, viewBox, show, setup) => {
    await p.setViewportSize({ width: w, height: h });
    const r = await p.evaluate(({ viewBox, show, setup }) => {
      const sc = document.querySelector('.scene:not(.mini)');
      document.querySelectorAll('body *').forEach((el) => { if (!el.contains(sc) && !sc.contains(el) && el !== sc) el.style.visibility = 'hidden'; });
      sc.setAttribute('viewBox', viewBox);
      sc.setAttribute('preserveAspectRatio', 'none');
      sc.style.visibility = 'hidden';
      sc.querySelectorAll('*').forEach((el) => { el.style.visibility = ''; });
      sc.querySelectorAll(show).forEach((el) => { el.style.visibility = 'visible'; });
      if (setup) (new Function('sc', setup))(sc);
      return true;
    }, { viewBox, show, setup });
    await p.waitForTimeout(150);
    await p.screenshot({ path: `${OUT}/${name}.png`, omitBackground: true });
  };
  const html = (cls, k) => `document.documentElement.classList.add(${cls.map((c) => `'${c}'`).join(',')}); sc.style.setProperty('--space-k', '${k}');`;
  for (const k of [1, 0]) {
    const s = html(['intro', 'descending'], k);
    await shot(`ark5_k${k}`, 180, 90, '0 0 180 90', '.ark-place',
      s + ` const a = sc.querySelector('.ark-place'); a.setAttribute('transform', 'translate(5 25) scale(5)'); a.classList.add('crisp'); a.style.filter = 'none';`);
  }
  await b.close();
})();
