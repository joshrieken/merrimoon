// Records the prototype's night around the lake (hooks.js Ambient) to WAV (float): a calm place (home, area-home)
// and an open one (area-7: more wind, water, crickets and frogs), each SECS long, plus the `click` sound recorded
// the same way, so tools/port/ambience.py can level the ambience against the sounds already in audio/sfx.
// TIME=day records the day instead (the light theme: birds for crickets). Start the prototype on port 4999
// first. SECS=200 OUT=dir [TIME=day] node tools/port/ambience.js
const { chromium } = require('/Users/facto/.npm/_npx/e41f203b7505f1fb/node_modules/playwright');
const fs = require('fs');
const OUT = process.env.OUT || __dirname + '/wav';
const SECS = Number(process.env.SECS || 200);
const DAY = process.env.TIME === 'day';
fs.mkdirSync(OUT, { recursive: true });

const tap = () => {
  try {
    localStorage.setItem('typecast:volume', JSON.stringify({ master: 100, music: 0, sounds: 100, ambience: 100 }));
    localStorage.setItem('typecast:music', 'off');
    if (window.__day) localStorage.setItem('typecast:theme', 'light');
  } catch (e) {}
  const Native = window.AudioContext;
  window.__rec = { on: false, L: [], R: [], rate: 44100 };
  class Tapped extends Native {
    constructor(o) {
      super(o);
      const real = super.destination;
      this.__tap = this.createGain();
      const sp = this.createScriptProcessor(4096, 2, 2);
      window.__rec.rate = this.sampleRate;
      sp.onaudioprocess = (e) => {
        if (window.__rec.on) {
          window.__rec.L.push(new Float32Array(e.inputBuffer.getChannelData(0)));
          window.__rec.R.push(new Float32Array(e.inputBuffer.getChannelData(1)));
        }
      };
      this.__tap.connect(sp); sp.connect(real);
    }
    get destination() { return this.__tap; }
  }
  window.AudioContext = Tapped; window.webkitAudioContext = Tapped;
};

// The recording so far as a 32-bit float stereo WAV blob (window.__wav); returns its length and the wall time.
const grab = () => {
  const r = window.__rec; r.on = false;
  const join = (a) => { const n = a.reduce((x, b) => x + b.length, 0); const o = new Float32Array(n); let k = 0; a.forEach((b) => { o.set(b, k); k += b.length; }); return o; };
  const L = join(r.L), R = join(r.R); const n = L.length;
  const buf = new ArrayBuffer(44 + n * 8); const v = new DataView(buf);
  const ws = (o, s) => { for (let j = 0; j < s.length; j++) v.setUint8(o + j, s.charCodeAt(j)); };
  ws(0, 'RIFF'); v.setUint32(4, 36 + n * 8, true); ws(8, 'WAVE'); ws(12, 'fmt '); v.setUint32(16, 16, true); v.setUint16(20, 3, true); v.setUint16(22, 2, true);
  v.setUint32(24, r.rate, true); v.setUint32(28, r.rate * 8, true); v.setUint16(32, 8, true); v.setUint16(34, 32, true); ws(36, 'data'); v.setUint32(40, n * 8, true);
  for (let j = 0; j < n; j++) { v.setFloat32(44 + j * 8, L[j], true); v.setFloat32(48 + j * 8, R[j], true); }
  window.__wav = new Blob([buf], { type: 'audio/wav' });
  return { captured: n / r.rate, wall: (performance.now() - r.t0) / 1000 };
};

async function one(browser, name, area, secs) {
  // Night: the dark theme follows the device; day: the light theme, chosen.
  const ctx = await browser.newContext({ acceptDownloads: true, colorScheme: DAY ? 'light' : 'dark' });
  const p = await ctx.newPage();
  await p.route('**/hooks.js*', async (route) => {
    const resp = await route.fetch();
    const body = (await resp.text()).replace('window.TypecastHooks = {', 'window.__Sfx = Sfx; window.TypecastHooks = {');
    await route.fulfill({ response: resp, body, headers: { ...resp.headers(), 'content-type': 'application/javascript' } });
  });
  if (DAY) await p.addInitScript(() => { window.__day = true; });
  await p.addInitScript(tap);
  await p.goto('http://localhost:4999/login');
  await p.evaluate(() => { const f = document.querySelector('form[action$="/dev/sign-in"]'); f.querySelector('input[name=name]').value = 'Recorder'; f.submit(); });
  await p.waitForURL('http://localhost:4999/'); await p.waitForTimeout(1500);
  await p.mouse.click(5, 5); await p.waitForTimeout(800);
  // The place's profile is read from the scene's area-* class on every tick; full level whatever the page.
  await p.evaluate((a) => {
    const sc = document.querySelector('.scene:not(.mini)');
    [...sc.classList].filter((c) => c.startsWith('area-')).forEach((c) => sc.classList.remove(c));
    sc.classList.add(`area-${a}`);
    window.__Sfx.ambientTo(1, 0.5);
  }, area);
  // Let it settle into the profile (its gains move with a 2 s time constant).
  await p.waitForTimeout(10000);
  if (name === 'calm') {
    await p.evaluate(() => { window.__rec.L = []; window.__rec.R = []; window.__rec.on = true; window.__rec.t0 = performance.now(); window.__Sfx.play('click'); });
    await p.waitForTimeout(1200);
    await save(p, 'click_ref', await p.evaluate(grab));
  }
  await p.evaluate(() => { window.__rec.L = []; window.__rec.R = []; window.__rec.on = true; window.__rec.t0 = performance.now(); });
  await p.waitForTimeout(secs * 1000);
  await save(p, `amb_${name}`, await p.evaluate(grab));
  await ctx.close();
}

async function save(p, name, info) {
  const dl = p.waitForEvent('download');
  await p.evaluate((f) => { const a = document.createElement('a'); a.href = URL.createObjectURL(window.__wav); a.download = f; document.body.appendChild(a); a.click(); a.remove(); }, `${name}.wav`);
  await (await dl).saveAs(`${OUT}/${name}.wav`);
  console.log(JSON.stringify({ name, captured: +info.captured.toFixed(2), wall: +info.wall.toFixed(2) }));
}

(async () => {
  const browser = await chromium.launch({ args: ['--autoplay-policy=no-user-gesture-required'] });
  await Promise.all([one(browser, 'calm', 'home', SECS), one(browser, 'open', '7', SECS)]);
  await browser.close();
})();
