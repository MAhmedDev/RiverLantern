// Put into the page by tools/serve_web.py at /diag.html. Tells the server what the browser is about to do, so that the log still says where it
// stopped if the tab hangs: every shader program with the time it took, every freeze, every line the game prints.
(() => {
  const t0 = performance.now(), at = () => ((performance.now() - t0) / 1000).toFixed(2).padStart(7) + ' s  ';
  const tell = s => { try { const x = new XMLHttpRequest(); x.open('POST', '/log', false); x.send(at() + s); } catch (e) { } };
  tell('PAGE ' + navigator.userAgent);
  for (const k of ['log', 'warn', 'error']) { const old = console[k]; console[k] = (...a) => { old.apply(console, a); tell(k.toUpperCase() + ' ' + a.join(' ').slice(0, 300)); }; }
  addEventListener('error', e => tell('PAGE ERROR ' + e.message));
  const P = WebGL2RenderingContext.prototype, parts = new WeakMap(), info = new WeakMap(); let n = 0, spent = 0, known = false;
  const wrap = (name, f) => { const old = P[name]; P[name] = function (...a) { return f.call(this, old, a); }; };
  const cold = new URLSearchParams(location.search).has('cold') ? '\n// ' + Math.random() : '';      // ?cold=1: nothing the browser has kept from last time fits
  wrap('shaderSource', function (old, a) { parts.set(a[0], a[1]); return old.call(this, a[0], a[1] + cold); });
  wrap('attachShader', function (old, a) { const i = info.get(a[0]) || { src: [] }; i.src.push(parts.get(a[1]) || ''); info.set(a[0], i); return old.apply(this, a); });
  wrap('linkProgram', function (old, a) {
    if (!known) { known = true; const e = this.getExtension('WEBGL_debug_renderer_info'); tell('CARD ' + (e ? this.getParameter(e.UNMASKED_RENDERER_WEBGL) : '?') + ', textures ' + this.getParameter(this.MAX_TEXTURE_IMAGE_UNITS)); }
    const i = info.get(a[0]) || { src: [''] }, all = i.src.join('\n'); i.n = ++n; i.size = all.length;
    i.name = [...new Set([...all.matchAll(/\bm_([a-z]\w+)/g)].map(m => m[1]))].slice(0, 7).join(',') || (all.match(/uniform \w+ (?:sampler\w+ )?(\w+)/) || [, '?'])[1];
    info.set(a[0], i); return old.apply(this, a);
  });
  wrap('getProgramParameter', function (old, a) {      // the first question about a program waits until it has been translated; COMPLETION_STATUS never does
    const i = info.get(a[0]); if (!i || i.done || a[1] === 0x91B1) return old.apply(this, a);
    i.done = true; tell(`shader ${i.n} begins, ${i.size} characters: ${i.name}`);
    const t = performance.now(), r = old.apply(this, a), ms = performance.now() - t; spent += ms;
    tell(`shader ${i.n} done in ${ms.toFixed(0)} ms, all so far ${(spent / 1000).toFixed(1)} s`); return r;
  });
  let last = performance.now(), frames = 0;
  const beat = () => { const now = performance.now(); frames++; if (now - last > 400) tell(`FREEZE of ${((now - last) / 1000).toFixed(1)} s ended, picture ${frames}`); last = performance.now(); requestAnimationFrame(beat); };
  requestAnimationFrame(beat);
})();
