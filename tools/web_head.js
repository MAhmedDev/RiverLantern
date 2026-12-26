// Runs in the page before the engine starts (tools/build_web.sh puts it there). Saves waiting between the game and the graphics card.
// The engine is not changed. If a later version of it writes its shaders differently, parts 2 and 3 no longer find anything and simply do nothing.
(() => {
  const P = WebGL2RenderingContext.prototype, stats = window.shaderStats = { unused: 0, unseen: 0, ahead: 0, taken: 0, missed: 0, missing: [] };
  const wrap = (name, f) => { const old = P[name]; P[name] = function (...a) { return f.call(this, old, a); }; };

  // 1. Every frame the engine asks which target is bound, whether clipping is on and whether a target is usable. The browser passes such a
  //    question to the card's process and stands still until the answer is there. The page knows the answers itself.
  const SCISSOR = 3089, FRAME = 36160, READ = 36008, DRAW = 36009, BOUND = 36006, COMPLETE = 36053;
  const state = new WeakMap(), of = gl => { let s = state.get(gl); if (!s) state.set(gl, s = { clip: false, draw: null, read: null, good: new WeakSet() }); return s; };
  wrap('enable', function (old, a) { if (a[0] === SCISSOR) of(this).clip = true; return old.apply(this, a); });
  wrap('disable', function (old, a) { if (a[0] === SCISSOR) of(this).clip = false; return old.apply(this, a); });
  wrap('bindFramebuffer', function (old, a) { const s = of(this), b = a[1] || null; if (a[0] !== READ) s.draw = b; if (a[0] !== DRAW) s.read = b; return old.apply(this, a); });
  wrap('deleteFramebuffer', function (old, a) { const s = of(this); if (a[0] && s.draw === a[0]) s.draw = null; if (a[0] && s.read === a[0]) s.read = null; return old.apply(this, a); });
  for (const k of ['framebufferTexture2D', 'framebufferTextureLayer', 'framebufferRenderbuffer'])
    wrap(k, function (old, a) { const s = of(this), b = a[0] === READ ? s.read : s.draw; if (b) s.good.delete(b); return old.apply(this, a); });
  wrap('getParameter', function (old, a) { return a[0] === SCISSOR ? of(this).clip : a[0] === BOUND ? of(this).draw : old.apply(this, a); });
  wrap('checkFramebufferStatus', function (old, a) {
    const s = of(this), b = a[0] === READ ? s.read : s.draw; if (b && s.good.has(b)) return COMPLETE;
    const r = old.apply(this, a); if (b && r === COMPLETE) s.good.add(b); return r;
  });

  // 1b. Graphics "Low" stretches the finished depth picture and "Ultra" takes it out of a picture with several samples for each point, both with
  //     the stencil in it. Chrome on Windows cannot do that on the card: it fetches the whole picture, waits for the card, converts it point by
  //     point and sends it back (copyDepthStencil in ANGLE's Blit11.cpp), so both ran far slower than "High". Depth alone stays on the card, and
  //     nobody reads the copied stencil: seen.gdshader and through.gdshader use the one they are drawn into. ?stencil=1 leaves all as it was.
  if (!new URLSearchParams(location.search).has('stencil')) {
    const DEPTH = 256, STENCIL = 1024, several = new WeakSet(), sampled = new WeakSet(); let buffer = null;      // storage and targets with several samples
    wrap('bindRenderbuffer', function (old, a) { buffer = a[1]; return old.apply(this, a); });
    wrap('renderbufferStorage', function (old, a) { if (buffer) several.delete(buffer); return old.apply(this, a); });
    wrap('renderbufferStorageMultisample', function (old, a) { if (buffer) several[a[1] > 0 ? 'add' : 'delete'](buffer); return old.apply(this, a); });
    wrap('framebufferRenderbuffer', function (old, a) { const s = of(this), b = a[0] === READ ? s.read : s.draw; if (b && a[3]) sampled[several.has(a[3]) ? 'add' : 'delete'](b); return old.apply(this, a); });
    wrap('blitFramebuffer', function (old, a) {
      const b = of(this).read;
      if ((a[8] & STENCIL) && (a[8] & DEPTH) && (a[2] - a[0] !== a[6] - a[4] || a[3] - a[1] !== a[7] - a[5] || (b && sampled.has(b)))) a[8] &= ~STENCIL;
      return old.apply(this, a);
    });
  }

  // 2. For every material the engine first translates four general shaders with all kinds of light in them, 1 to 2 seconds each on Windows, and
  //    then draws only with special ones that leave out what is not there. The general ones become empty: nothing is ever drawn with them.
  // 3. From a general one the special ones can be foretold. They wait in a line and are translated a few at a time, side by side, and are ready when
  //    the engine asks for them. Never all at once: then one that is needed at this moment has to wait for 190 others, 12 seconds on Windows.
  const HEAD = '#define DISABLE_REFLECTION_PROBE\n#define USE_RADIANCE_MAP\n#define BASE_PASS\n#define APPLY_TONEMAPPING\n';
  const NO = { v: '#version 300 es\nvoid main() { gl_Position = vec4(0.0); }\n', f: '#version 300 es\nprecision mediump float;\nout vec4 c;\nvoid main() { c = vec4(0.0); }\n' };
  const defs = s => s.split(' ').map(d => '#define ' + d + '\n').join('');
  const NEAR = 'DISABLE_REFLECTION_PROBE DISABLE_FOG USE_RADIANCE_MAP ', SUN = NEAR + 'SHADOW_MODE_PCF_5 BASE_PASS USE_ADDITIVE_LIGHTING', FLAT = NEAR + 'BASE_PASS';
  const FEW = ['DISABLE_LIGHTMAP DISABLE_LIGHT_OMNI DISABLE_LIGHT_SPOT DISABLE_LIGHT_AREA ', 'DISABLE_LIGHTMAP DISABLE_LIGHT_SPOT DISABLE_LIGHT_AREA '];      // without lamps near by, and with
  const BAR = ['DISABLE_LIGHTMAP DISABLE_LIGHT_OMNI DISABLE_LIGHT_AREA ', 'DISABLE_LIGHTMAP DISABLE_LIGHT_AREA '];                                      // the same on the title, which has a spotlight
  const SHADE = [defs('DISABLE_LIGHTMAP DISABLE_LIGHT_DIRECTIONAL DISABLE_LIGHT_OMNI DISABLE_LIGHT_SPOT DISABLE_LIGHT_AREA DISABLE_FOG RENDER_SHADOWS')];
  const special = f => {
    const flat = f.includes('#define MODE_UNSHADED\n'), many = f.includes('#define USE_INSTANCING\n');
    if (/#define MODE_RENDER_DEPTH\s/.test(f)) return flat ? [] : SHADE;      // equal things are put together for the shadows, so always both
    if (window.shaderUse !== 'both' && many !== (window.shaderUse === 'many')) return [];
    const face = !many && /\bm_(rim_power|leg_swing)\b/.test(f) ? FEW.map(l => defs(l + 'DISABLE_REFLECTION_PROBE DISABLE_FOG BASE_PASS APPLY_TONEMAPPING')) : [];      // the portraits
    return (!later ? FEW : flat ? [FEW[0]] : [...BAR, FEW[0]]).map(l => defs(l + (flat ? FLAT : SUN))).concat(face);
  };
  let later = [];      // what the title draws with, to be made ready for the match as well as soon as the title is there
  window.shaderUse = 'one';      // view/warmup.gd says what comes next: things drawn one by one, in swarms, or both
  window.startMatchShaders = () => { const all = later || []; later = null; window.shaderUse = 'both'; for (const [gl, i] of all) ahead(gl, i); };
  const ahead = (gl, i) => {
    for (const h of special(i.f)) {
      const j = { v: i.v.replace(HEAD, h), f: i.f.replace(HEAD, h), at: i.at, out: '' }, k = key(j);
      if (!ready.has(k)) { j.gl = gl; ready.set(k, j); line.push(j); stats.ahead++; }
    }
    if (line.length && !pump) pump = setInterval(work, 10);
  };
  const MOST = Math.max(1, Math.min(8, (navigator.hardwareConcurrency || 4) - 3)), line = [], flying = [];
  let pump = 0, parallel;
  const done = j => { const e = parallel || (parallel = j.gl.getExtension('KHR_parallel_shader_compile') || {}); return !e.COMPLETION_STATUS_KHR || raw.getProgramParameter.call(j.gl, j.p, e.COMPLETION_STATUS_KHR) !== false; };
  const work = () => {
    for (let n = flying.length - 1; n >= 0; n--) if (flying[n].taken || done(flying[n])) flying.splice(n, 1);
    while (line.length && flying.length < MOST) { const j = line.shift(); if (!j.p) { j.p = make(j.gl, j); flying.push(j); } }
    if (!line.length && !flying.length) { clearInterval(pump); pump = 0; }
  };
  window.shadersDone = () => stats.ahead ? 1 - (line.filter(j => !j.p).length + flying.length) / stats.ahead : 1;      // 0 to 1, for the Play button
  const text = new WeakMap(), plan = new WeakMap(), real = new WeakMap(), kind = new WeakMap(), ready = new Map();
  const planOf = p => { let i = plan.get(p); if (!i) plan.set(p, i = { v: '', f: '', at: [], out: '' }); return i; };
  const key = i => i.v + '\0' + i.f + '\0' + JSON.stringify(i.at) + i.out;
  const now = p => real.get(p) || p;
  const raw = {}; for (const k of ['createShader', 'shaderSource', 'compileShader', 'createProgram', 'attachShader', 'bindAttribLocation', 'transformFeedbackVaryings', 'linkProgram', 'deleteShader', 'deleteProgram', 'useProgram', 'getProgramParameter']) raw[k] = P[k];
  const make = (gl, i) => {
    const p = raw.createProgram.call(gl);
    for (const [t, s] of [[gl.VERTEX_SHADER, i.v], [gl.FRAGMENT_SHADER, i.f]]) { const sh = raw.createShader.call(gl, t); raw.shaderSource.call(gl, sh, s); raw.compileShader.call(gl, sh); raw.attachShader.call(gl, p, sh); raw.deleteShader.call(gl, sh); }
    for (const a of i.at) raw.bindAttribLocation.call(gl, p, a[0], a[1]);
    raw.linkProgram.call(gl, p); return p;
  };
  wrap('createShader', function (old, a) { const s = old.apply(this, a); if (s) kind.set(s, a[0] === this.VERTEX_SHADER ? 'v' : 'f'); return s; });
  wrap('shaderSource', function (old, a) { text.set(a[0], a[1]); return old.apply(this, a); });
  wrap('compileShader', function () { });                                                          // not before it is known what for, see linkProgram
  wrap('getShaderParameter', function (old, a) { return a[1] === this.COMPILE_STATUS && !this.isContextLost() ? true : old.apply(this, a); });
  wrap('attachShader', function (old, a) { planOf(a[0])[kind.get(a[1])] = text.get(a[1]) || ''; planOf(a[0])[kind.get(a[1]) + 's'] = a[1]; });
  wrap('detachShader', function () { });
  wrap('bindAttribLocation', function (old, a) { planOf(a[0]).at.push([a[1], a[2]]); });
  wrap('transformFeedbackVaryings', function (old, a) { planOf(a[0]).out = JSON.stringify([a[1], a[2]]); planOf(a[0]).tf = [a[1], a[2]]; });
  wrap('linkProgram', function (old, a) {
    const i = planOf(a[0]), general = i.v.includes(HEAD) && i.f.includes(HEAD);
    if (general) {
      stats.unused++;
      real.set(a[0], make(this, { v: NO.v, f: NO.f, at: [] }));
      ahead(this, i); if (later) later.push([this, i]);
      return;
    }
    if (window.warming && ['DISABLE_LIGHT_DIRECTIONAL', 'DISABLE_LIGHT_OMNI', 'BASE_PASS', 'APPLY_TONEMAPPING'].every(d => i.f.includes('#define ' + d + '\n'))) {
      stats.unseen++; real.set(a[0], make(this, { v: NO.v, f: NO.f, at: [] })); return;      // the hidden window of view/warmup.gd
    }
    const k = key(i), j = ready.get(k);
    if (j) { ready.delete(k); if (!j.p) j.p = make(this, j); j.taken = true; real.set(a[0], j.p); stats.taken++; return; }
    if (i.f.includes('#define BASE_PASS\n') || i.f.includes('#define RENDER_SHADOWS\n')) { stats.missed++; stats.missing.push((window.inMatch ? 'M ' : 'T ') + (i.f.match(/\bm_\w+/g) || []).slice(0, 3) + ' ' + (i.f.includes('#define USE_INSTANCING\n') ? 'many ' : 'one ') + i.f.slice(16, i.f.indexOf('\n\n')).replace(/#define /g, '').replace(/\n/g, ' ')); }
    const p = raw.createProgram.call(this);
    for (const s of [i.vs, i.fs]) { raw.compileShader.call(this, s); raw.attachShader.call(this, p, s); }
    for (const b of i.at) raw.bindAttribLocation.call(this, p, b[0], b[1]);
    if (i.tf) raw.transformFeedbackVaryings.call(this, p, i.tf[0], i.tf[1]);
    raw.linkProgram.call(this, p); real.set(a[0], p);
  });
  for (const k of ['getProgramParameter', 'getProgramInfoLog', 'getUniformLocation', 'getActiveUniform', 'getActiveUniforms', 'getUniformBlockIndex', 'getUniformIndices', 'getActiveUniformBlockParameter',
    'getActiveUniformBlockName', 'uniformBlockBinding', 'getAttribLocation', 'getActiveAttrib', 'getFragDataLocation', 'getTransformFeedbackVarying', 'validateProgram', 'useProgram', 'deleteProgram'])
    wrap(k, function (old, a) { if (a[0]) a[0] = now(a[0]); return old.apply(this, a); });
})();
