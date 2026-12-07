// Records each song of the prototype's Music (hooks.js) with its trip layers as separate, aligned stems: the
// song itself (`<i>.wav`), and what a trip adds (hooks.js "The trip builds the music"): a fish on (`<i>_m1.wav`:
// the pulsing bass and the shaker), the line getting tight (`<i>_m2.wav`: a kick on every beat) and a streak
// (`<i>_rush.wav`: open hats on the off-beats). The layers are forced on for the whole song and routed away from
// the song's own buses (and the kick's pump), each through a copy of the music's chain at its playing level, so
// the song stem is the song as heard with no fish on. Then python3 -I tools/port/convert.py stems.
// Start the prototype on port 4999 first. ONLY=0,1 SECS=198 OUT=dir node tools/port/stems.js
const { chromium } = require('/Users/facto/.npm/_npx/e41f203b7505f1fb/node_modules/playwright');
const fs = require('fs');
const OUT = process.env.OUT || __dirname + '/wav';
const BATCH = 2;
const STEMS = ['m1', 'm2', 'rush'];
fs.mkdirSync(OUT, { recursive: true });

const tap = (stems) => {
  try { localStorage.setItem('typecast:volume', JSON.stringify({ master: 100, music: 100, sounds: 0, ambience: 0 })); } catch (e) {}
  const Native = window.AudioContext;
  window.__rec = { on: false, ch: [], rate: 44100 };
  window.__stems = true;
  class Tapped extends Native {
    constructor(o) {
      super(o);
      const real = super.destination;
      this.__tap = this.createGain();
      this.__tap.connect(real);
      const n = 2 + stems.length * 2;
      const merger = this.createChannelMerger(n);
      const into = (node, ch) => { const s = this.createChannelSplitter(2); node.connect(s); s.connect(merger, 0, ch); s.connect(merger, 1, ch + 1); };
      into(this.__tap, 0);
      // Each layer's own copy of the music's buses (hooks.js Music buses: inst through the brightness filter,
      // the kit a little louder), at the music's playing level (LEVEL).
      window.__stemNodes = {};
      stems.forEach((name, i) => {
        const mus = this.createGain(); mus.gain.value = 0.34;
        const bright = this.createBiquadFilter(); bright.type = 'lowpass'; bright.frequency.value = 3000; bright.Q.value = 0.5;
        const inst = this.createGain(); inst.connect(bright).connect(mus);
        const kit = this.createGain(); kit.gain.value = 1.15; kit.connect(mus);
        into(mus, 2 + i * 2);
        window.__stemNodes[name] = { inst, kit };
      });
      const sp = this.createScriptProcessor(4096, n, 2);
      window.__rec.rate = this.sampleRate;
      window.__rec.ch = Array.from({ length: n }, () => []);
      sp.onaudioprocess = (e) => {
        if (!window.__rec.on) return;
        for (let c = 0; c < n; c++) window.__rec.ch[c].push(new Float32Array(e.inputBuffer.getChannelData(c)));
      };
      merger.connect(sp); sp.connect(real);
    }
    get destination() { return this.__tap; }
  }
  window.AudioContext = Tapped; window.webkitAudioContext = Tapped;
};

// hooks.js with Music and the Sfx handle exposed, and the trip layers forced on and sent to their stems.
const patch = (body) => {
  const swap = (from, to) => {
    if (!body.includes(from)) throw new Error('patch: not found: ' + from.slice(0, 60));
    body = body.split(from).join(to);
  };
  swap('toggleMusic() { Music.toggle(); },', 'toggleMusic() { Music.toggle(); },\n      music() { return Music; },');
  swap('window.TypecastHooks = {', 'window.__Sfx = Sfx; window.TypecastHooks = {');
  swap('      let inst = null;\n', '      let inst = null;\n      const __to = (n, kind) => (window.__layer && window.__stemNodes) ? window.__stemNodes[window.__layer][kind] : n;\n');
  swap('g.connect(p).connect(inst); }', 'g.connect(p).connect(__to(inst, "inst")); }');
  swap('        else g.connect(inst);', '        else g.connect(__to(inst, "inst"));');
  swap('src.connect(bp).connect(ng).connect(inst);', 'src.connect(bp).connect(ng).connect(__to(inst, "inst"));');
  swap('src.connect(flt).connect(g).connect(kit);', 'src.connect(flt).connect(g).connect(__to(kit, "kit"));');
  swap('o.connect(g).connect(kit);', 'o.connect(g).connect(__to(kit, "kit"));');
  swap('src.connect(bp).connect(g).connect(kit);', 'src.connect(bp).connect(g).connect(__to(kit, "kit"));');
  swap('inst.gain.setValueAtTime(1, t);', 'if (!window.__layer) inst.gain.setValueAtTime(1, t);');
  swap('inst.gain.linearRampToValueAtTime(0.62, t + 0.015);', 'if (!window.__layer) inst.gain.linearRampToValueAtTime(0.62, t + 0.015);');
  swap('inst.gain.setTargetAtTime(1, t + 0.03, 0.09);', 'if (!window.__layer) inst.gain.setTargetAtTime(1, t + 0.03, 0.09);');
  swap('        if (mood > 0) {\n', '        window.__layer = window.__stems ? "m1" : null;\n        if (mood > 0 || window.__stems) {\n');
  swap('        if (mood > 1) for', '        window.__layer = window.__stems ? "m2" : null;\n        if (mood > 1 || window.__stems) for');
  swap('        if (rush) for (let b = 0; b < bl; b += 1) DRUM.open(at(b + 0.5), 0.35);', '        window.__layer = window.__stems ? "rush" : null;\n        if (rush || window.__stems) for (let b = 0; b < bl; b += 1) DRUM.open(at(b + 0.5), 0.35);\n        window.__layer = null;');
  return body;
};

const grab = (c0) => {
  const r = window.__rec;
  const ch = r.ch;
  const join = (a) => { const n = a.reduce((x, b) => x + b.length, 0); const o = new Float32Array(n); let k = 0; a.forEach((b) => { o.set(b, k); k += b.length; }); return o; };
  const L = join(ch[c0]), R = join(ch[c0 + 1]); const n = L.length;
  const buf = new ArrayBuffer(44 + n * 8); const v = new DataView(buf);
  const ws = (o, s) => { for (let j = 0; j < s.length; j++) v.setUint8(o + j, s.charCodeAt(j)); };
  ws(0, 'RIFF'); v.setUint32(4, 36 + n * 8, true); ws(8, 'WAVE'); ws(12, 'fmt '); v.setUint32(16, 16, true); v.setUint16(20, 3, true); v.setUint16(22, 2, true);
  v.setUint32(24, r.rate, true); v.setUint32(28, r.rate * 8, true); v.setUint16(32, 8, true); v.setUint16(34, 32, true); ws(36, 'data'); v.setUint32(40, n * 8, true);
  for (let j = 0; j < n; j++) { v.setFloat32(44 + j * 8, L[j], true); v.setFloat32(48 + j * 8, R[j], true); }
  window.__wav = new Blob([buf], { type: 'audio/wav' });
  return n / r.rate;
};

async function one(browser, i, secs) {
  const ctx = await browser.newContext({ acceptDownloads: true, viewport: { width: 800, height: 600 } });
  const p = await ctx.newPage(); p.setDefaultTimeout(60000);
  await p.route('**/hooks.js*', async (route) => {
    const resp = await route.fetch();
    await route.fulfill({ response: resp, body: patch(await resp.text()), headers: { ...resp.headers(), 'content-type': 'application/javascript' } });
  });
  await p.addInitScript(tap, STEMS);
  await p.goto('http://localhost:4999/login');
  await p.evaluate(() => { const f = document.querySelector('form[action$="/dev/sign-in"]'); f.querySelector('input[name=name]').value = 'Recorder'; f.submit(); });
  await p.waitForURL('http://localhost:4999/'); await p.waitForTimeout(1500);
  await p.mouse.click(5, 5); await p.waitForTimeout(1000);
  await p.evaluate(() => { window.__Sfx.music().stop(); });
  await p.waitForTimeout(1500);
  await p.evaluate((k) => { window.__rec.ch.forEach((c) => { c.length = 0; }); window.__rec.on = true; window.__rec.t0 = performance.now(); window.__Sfx.music().play(k); }, i);
  await p.waitForTimeout(secs * 1000);
  const wall = await p.evaluate(() => { window.__rec.on = false; return (performance.now() - window.__rec.t0) / 1000; });
  const files = [[0, `${i}`], ...STEMS.map((s, k) => [2 + k * 2, `${i}_${s}`])];
  let captured = 0;
  for (const [c0, name] of files) {
    captured = await p.evaluate(grab, c0);
    const dl = p.waitForEvent('download');
    await p.evaluate((f) => { const a = document.createElement('a'); a.href = URL.createObjectURL(window.__wav); a.download = f; document.body.appendChild(a); a.click(); a.remove(); }, `${name}.wav`);
    await (await dl).saveAs(`${OUT}/${name}.wav`);
  }
  await ctx.close();
  console.log(JSON.stringify({ i, captured: +captured.toFixed(2), wall: +wall.toFixed(2) }));
}

(async () => {
  const browser = await chromium.launch({ args: ['--autoplay-policy=no-user-gesture-required'] });
  const songs = (process.env.ONLY || '0,1,2,3,4,5,6').split(',').map(Number);
  const secs = Number(process.env.SECS || 198);
  for (let k = 0; k < songs.length; k += BATCH) {
    await Promise.all(songs.slice(k, k + BATCH).map((i) => one(browser, i, secs).catch((e) => console.log('FAIL', i, e.message))));
  }
  await browser.close();
})();
