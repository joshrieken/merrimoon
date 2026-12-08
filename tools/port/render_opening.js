// Superseded for the ark (render_ark.js, 5 px a unit) and the shuttle (now 1x: every other pixel of these 2x renders).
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
  // Space, above the lake: the dark, the far stars, the near ones, the galaxy's glow, in each look.
  for (const k of [1, 0]) {
    const s = html(['intro', 'descending'], k);
    await shot(`space_base_k${k}`, 320, 800, '0 -620 320 800', '.space > rect, .space-top', s);
    await shot(`space_far_k${k}`, 320, 800, '0 -620 320 800', '.space .stars.high', s);
    await shot(`space_glow_k${k}`, 320, 800, '0 -620 320 800', '.space > :not(rect):not(.stars), .low-deep-sky', s);
    // The ark, big and crisp (8 pixels to a scene unit), in each look.
    await shot(`ark_big_k${k}`, 288, 144, '0 0 288 144', '.ark-place',
      s + ` const a = sc.querySelector('.ark-place'); window.__arkRest = window.__arkRest || a.getAttribute('transform'); a.setAttribute('transform', 'translate(8 40) scale(8)'); a.classList.add('crisp'); a.style.filter = 'none';`);
  }
  info.arkRest = await p.evaluate(() => window.__arkRest);
  info.arkBBox = await p.evaluate(() => { const b = document.querySelector('.ark-place').getBBox(); return [b.x, b.y, b.width, b.height]; });
  info.arkLight = await p.evaluate(() => { const l = document.querySelector('.ark-light'); if (!l) return null; const b = l.getBBox(); return [b.x, b.y, b.width, b.height, l.getAttribute('class')]; });
  // The shuttle at twice size, in its own frame (origin at 18,38): body, the hatch and cabin, the ramp, the beam.
  const sh = `document.documentElement.classList.remove('intro','descending'); const sp = sc.querySelector('.shuttle-place'); sp.style.display = 'inline'; sp.style.transform = 'translate(18px, 38px) scale(2)'; sp.style.transformOrigin = '0 0'; sc.querySelectorAll('.shuttle, .shuttle-ramp').forEach((e) => e.style.transform = 'none'); sc.querySelectorAll('.shuttle-inside, .shuttle-hatch, .shuttle-beam').forEach((e) => e.style.opacity = '1'); sp.style.filter = 'none';`;
  await shot('shuttle_body', 220, 200, '0 0 220 200', '.shuttle-place', sh + ` sc.querySelectorAll('.shuttle-inside, .shuttle-hatch, .shuttle-ramp, .shuttle-beam').forEach((e) => e.style.visibility = 'hidden');`);
  await shot('shuttle_hatch', 220, 200, '0 0 220 200', '.shuttle-hatch, .shuttle-inside', sh);
  await shot('shuttle_ramp', 220, 200, '0 0 220 200', '.shuttle-ramp', sh);
  await shot('shuttle_beam', 220, 200, '0 0 220 200', '.shuttle-beam', sh);
  info.shuttle = await p.evaluate(() => {
    const bb = (s) => { const e = document.querySelector(s); if (!e) return null; const b = e.getBBox(); return [b.x, b.y, b.width, b.height].map((v) => +v.toFixed(2)); };
    return { place: bb('.shuttle-place'), ship: bb('.shuttle'), ramp: bb('.shuttle-ramp'), beam: bb('.shuttle-beam'), hatch: bb('.shuttle-hatch') };
  });
  // The pier without the bucket and tackle box, and those on their own (lake frame, night look).
  const lake = `document.documentElement.classList.remove('intro','descending'); sc.style.setProperty('--space-k','0');`;
  await shot('pier', 320, 180, '0 0 320 180', '.pier', lake + ` sc.querySelectorAll('.pier-bucket, .tackle-box').forEach((e) => e.style.visibility = 'hidden');`);
  await shot('bucket', 320, 180, '0 0 320 180', '.pier-bucket', lake + ` sc.querySelectorAll('.pier-bucket').forEach((e) => { e.style.opacity = '1'; e.style.transform = 'none'; });`);
  await shot('tackle', 320, 180, '0 0 320 180', '.tackle-box', lake + ` sc.querySelectorAll('.tackle-box').forEach((e) => { e.style.opacity = '1'; e.style.transform = 'none'; });`);
  info.bucket = await p.evaluate(() => { const e = document.querySelector('.pier-bucket'); return e && [e.getAttribute('transform'), e.parentElement.getAttribute('class')]; });
  console.log(JSON.stringify(info));
  await b.close();
})();
