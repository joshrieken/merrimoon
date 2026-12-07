// Records named prototype sounds (hooks.js Sfx) to WAV (float), and the space hum (a steady stretch, for a loop).
// Start the prototype on port 4999 first. NAMES=eject,dock HUM=1 OUT=dir node tools/port/sfx.js
const { chromium } = require('/Users/facto/.npm/_npx/e41f203b7505f1fb/node_modules/playwright');
const fs = require('fs');
const OUT = process.env.OUT || __dirname + '/wav';
fs.mkdirSync(OUT, { recursive: true });
const tap = () => {
  try { localStorage.setItem('typecast:volume', JSON.stringify({ master: 100, music: 0, sounds: 100, ambience: 0 })); localStorage.setItem('typecast:music', 'off'); } catch (e) {}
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
const grab = (trim) => {
  const r = window.__rec; r.on = false;
  const join = (a) => { const n = a.reduce((x, b) => x + b.length, 0); const o = new Float32Array(n); let k = 0; a.forEach((b) => { o.set(b, k); k += b.length; }); return o; };
  const L = join(r.L), R = join(r.R);
  let a = 0, b = L.length - 1;
  if (trim) {
    const th = 0.0005;
    while (a < L.length && Math.abs(L[a]) < th && Math.abs(R[a]) < th) a++;
    while (b > a && Math.abs(L[b]) < th && Math.abs(R[b]) < th) b--;
    a = Math.max(0, a - 32); b = Math.min(L.length - 1, b + Math.floor(r.rate * 0.05));
  }
  const n = b - a + 1; const buf = new ArrayBuffer(44 + n * 8); const v = new DataView(buf);
  const ws = (o, s) => { for (let j = 0; j < s.length; j++) v.setUint8(o + j, s.charCodeAt(j)); };
  ws(0, 'RIFF'); v.setUint32(4, 36 + n * 8, true); ws(8, 'WAVE'); ws(12, 'fmt '); v.setUint32(16, 16, true); v.setUint16(20, 3, true); v.setUint16(22, 2, true);
  v.setUint32(24, r.rate, true); v.setUint32(28, r.rate * 8, true); v.setUint16(32, 8, true); v.setUint16(34, 32, true); ws(36, 'data'); v.setUint32(40, n * 8, true);
  let peak = 0;
  for (let j = 0; j < n; j++) { v.setFloat32(44 + j * 8, L[a + j], true); v.setFloat32(48 + j * 8, R[a + j], true); peak = Math.max(peak, Math.abs(L[a + j])); }
  window.__wav = new Blob([buf], { type: 'audio/wav' });
  return { secs: +(n / r.rate).toFixed(2), peak: +peak.toFixed(3) };
};
(async () => {
  const b = await chromium.launch({ args: ['--autoplay-policy=no-user-gesture-required'] });
  const ctx = await b.newContext({ acceptDownloads: true });
  const p = await ctx.newPage(); p.setDefaultTimeout(30000);
  await p.route('**/hooks.js*', async (route) => {
    const resp = await route.fetch(); let body = await resp.text();
    body = body.replace('window.TypecastHooks = {', 'window.__Sfx = Sfx; window.TypecastHooks = {');
    await route.fulfill({ response: resp, body, headers: { ...resp.headers(), 'content-type': 'application/javascript' } });
  });
  await p.addInitScript(tap);
  await p.goto('http://localhost:4999/login');
  await p.evaluate(() => { const f = document.querySelector('form[action$="/dev/sign-in"]'); f.querySelector('input[name=name]').value = 'Tester'; f.submit(); });
  await p.waitForURL('http://localhost:4999/'); await p.waitForTimeout(1500);
  await p.mouse.click(5, 5); await p.waitForTimeout(800);
  const save = async (name, info) => {
    const dl = p.waitForEvent('download');
    await p.evaluate((n) => { const a = document.createElement('a'); a.href = URL.createObjectURL(window.__wav); a.download = n; document.body.appendChild(a); a.click(); a.remove(); }, name + '.wav');
    await (await dl).saveAs(`${OUT}/${name}.wav`);
    console.log(name, JSON.stringify(info));
  };
  for (const name of (process.env.NAMES || '').split(',').filter(Boolean)) {
    await p.evaluate(() => { window.__rec.L = []; window.__rec.R = []; window.__rec.on = true; });
    await p.evaluate((n) => window.__Sfx.play(n), name);
    await p.waitForTimeout(Number(process.env.WAIT || 3500));
    await save(name, await p.evaluate(grab, true));
  }
  // Odile's spoken hellos (Sfx odileHi), one file per word in HELLO_WORDS (a JSON list), as hello_<i>.wav.
  if (process.env.HELLO_WORDS) {
    const words = JSON.parse(require('fs').readFileSync(process.env.HELLO_WORDS, 'utf8'));
    for (let i = 0; i < words.length; i += 1) {
      await p.evaluate(() => { window.__rec.L = []; window.__rec.R = []; window.__rec.on = true; });
      await p.evaluate((w) => window.__Sfx.play('odileHi', w), words[i]);
      await p.waitForTimeout(2600);
      await save(`hello_${i}`, await p.evaluate(grab, true));
    }
  }
  if (process.env.HUM) {
    await p.evaluate(() => window.__Sfx.spaceHum(true, 0.05));
    await p.waitForTimeout(11000);
    await p.evaluate(() => { window.__rec.L = []; window.__rec.R = []; window.__rec.on = true; });
    await p.waitForTimeout(34000);
    await save('spaceHum', await p.evaluate(grab, false));
  }
  await b.close();
})();
