// Usage: start the prototype on port 4999 (PORT=4999 mix phx.server in ../typecast), then
// node tools/port/record.js (ONLY=0,1 SECS=232 OUT=dir); then python3 -I tools/port/convert.py reads ./wav.
// Keep the machine otherwise idle while it records: a busy browser drops audio (check captured vs wall).
// Records each song of the prototype's Music (hooks.js) to WAV: one page per song, a few at a time.
const { chromium } = require('/Users/facto/.npm/_npx/e41f203b7505f1fb/node_modules/playwright');
const fs = require('fs');
const OUT = process.env.OUT || __dirname + "/wav";
const BATCH = 4;
fs.mkdirSync(OUT, { recursive: true });

const tap = () => {
  try { localStorage.setItem('typecast:volume', JSON.stringify({ master: 100, music: 100, sounds: 0, ambience: 0 })); } catch (e) {}
  const Native = window.AudioContext;
  window.__rec = { on: false, L: [], R: [], rate: 44100, n: 0 };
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

async function one(browser, i, name, secs) {
  const ctx = await browser.newContext({ acceptDownloads: true, viewport: { width: 800, height: 600 } });
  const p = await ctx.newPage(); p.setDefaultTimeout(30000);
  await p.route('**/hooks.js*', async (route) => {
    const resp = await route.fetch();
    let body = await resp.text();
    body = body.replace('toggleMusic() { Music.toggle(); },', 'toggleMusic() { Music.toggle(); },\n      music() { return Music; },')
      .replace('window.TypecastHooks = {', 'window.__Sfx = Sfx; window.TypecastHooks = {');
    await route.fulfill({ response: resp, body, headers: { ...resp.headers(), 'content-type': 'application/javascript' } });
  });
  await p.addInitScript(tap);
  await p.goto('http://localhost:4999/login');
  await p.evaluate(() => { const f = document.querySelector('form[action$="/dev/sign-in"]'); f.querySelector('input[name=name]').value = 'Recorder'; f.submit(); });
  await p.waitForURL('http://localhost:4999/'); await p.waitForTimeout(1500);
  await p.mouse.click(5, 5); await p.waitForTimeout(1000);
  await p.evaluate(() => { window.__Sfx.music().stop(); });
  await p.waitForTimeout(1500);
  await p.evaluate((k) => { window.__rec.L = []; window.__rec.R = []; window.__rec.on = true; window.__rec.t0 = performance.now(); window.__Sfx.music().play(k); }, i);
  await p.waitForTimeout(secs * 1000);
  const info = await p.evaluate(() => {
    const r = window.__rec; r.on = false;
    const wall = (performance.now() - r.t0) / 1000;
    const join = (a) => { const n = a.reduce((x, b) => x + b.length, 0); const o = new Float32Array(n); let k = 0; a.forEach((b) => { o.set(b, k); k += b.length; }); return o; };
    const L = join(r.L), R = join(r.R); const n = L.length;
    const buf = new ArrayBuffer(44 + n * 8); const v = new DataView(buf);
    const ws = (o, s) => { for (let j = 0; j < s.length; j++) v.setUint8(o + j, s.charCodeAt(j)); };
    // 32-bit float WAV: normalized later, all songs by the same gain.
    ws(0, 'RIFF'); v.setUint32(4, 36 + n * 8, true); ws(8, 'WAVE'); ws(12, 'fmt '); v.setUint32(16, 16, true); v.setUint16(20, 3, true); v.setUint16(22, 2, true);
    v.setUint32(24, r.rate, true); v.setUint32(28, r.rate * 8, true); v.setUint16(32, 8, true); v.setUint16(34, 32, true); ws(36, 'data'); v.setUint32(40, n * 8, true);
    let peak = 0;
    for (let j = 0; j < n; j++) { v.setFloat32(44 + j * 8, L[j], true); v.setFloat32(48 + j * 8, R[j], true); peak = Math.max(peak, Math.abs(L[j]), Math.abs(R[j])); }
    window.__wav = new Blob([buf], { type: 'audio/wav' });
    return { captured: n / r.rate, wall, peak };
  });
  const dl = p.waitForEvent('download');
  await p.evaluate((f) => { const a = document.createElement('a'); a.href = URL.createObjectURL(window.__wav); a.download = f; document.body.appendChild(a); a.click(); a.remove(); }, `${i}.wav`);
  await (await dl).saveAs(`${OUT}/${i}.wav`);
  await ctx.close();
  console.log(JSON.stringify({ i, name, captured: +info.captured.toFixed(2), wall: +info.wall.toFixed(2), peak: +info.peak.toFixed(3) }));
}

(async () => {
  const browser = await chromium.launch({ args: ['--autoplay-policy=no-user-gesture-required'] });
  // Songs and how long to record: the rotation plays a song 190 s then fades over a few seconds; a `once`
  // song plays its form through.
  const probe = await browser.newPage();
  await probe.route('**/hooks.js*', async (route) => {
    const resp = await route.fetch(); let body = await resp.text();
    body = body.replace('toggleMusic() { Music.toggle(); },', 'toggleMusic() { Music.toggle(); },\n      music() { return Music; },').replace('window.TypecastHooks = {', 'window.__Sfx = Sfx; window.TypecastHooks = {');
    await route.fulfill({ response: resp, body, headers: { ...resp.headers(), 'content-type': 'application/javascript' } });
  });
  await probe.goto('http://localhost:4999/login');
  await probe.evaluate(() => { const f = document.querySelector('form[action$="/dev/sign-in"]'); f.querySelector('input[name=name]').value = 'Recorder'; f.submit(); });
  await probe.waitForURL('http://localhost:4999/');
  const songs = await probe.evaluate(() => window.__Sfx.music().songs());
  await probe.close();
  const only = process.env.ONLY ? process.env.ONLY.split(',').map(Number) : null;
  const jobs = songs.map((s, i) => ({ i, name: s.name, secs: process.env.SECS ? Number(process.env.SECS) : (s.audition ? 200 : 198) })).filter((j) => !only || only.includes(j.i));
  console.log('songs', JSON.stringify(songs.map((s) => s.name)));
  for (let k = 0; k < jobs.length; k += BATCH) {
    await Promise.all(jobs.slice(k, k + BATCH).map((j) => one(browser, j.i, j.name, j.secs).catch((e) => console.log('FAIL', j.i, e.message))));
  }
  await browser.close();
})();
