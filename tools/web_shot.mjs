// Pictures of the browser version in a real Chrome without a window.
// usage: node tools/web_shot.mjs <build folder> <output folder> "<options as in the address: hero=carmela&auto=1&town=iquitos>" <second> [second ...]
// Serves the build on a free port, prints what the page reports as errors, and closes everything it started. CHROME=/path chooses another browser.
// Exit code: 0 pictures taken, 1 something failed. Whether the game looks right is for you to see.
import { spawn } from 'node:child_process';
import fs from 'node:fs'; import net from 'node:net'; import os from 'node:os'; import path from 'node:path';

const [folder, out, options, ...seconds] = process.argv.slice(2);
if (!seconds.length || !fs.existsSync(path.join(folder, 'index.html'))) { console.log('usage: node tools/web_shot.mjs <build folder> <output folder> "<options>" <second> [second ...]'); process.exit(2); }
const sleep = ms => new Promise(r => setTimeout(r, ms));
const free = () => new Promise(r => { const s = net.createServer().listen(0, '127.0.0.1', () => { const p = s.address().port; s.close(() => r(p)); }); });
const page = await free(), talk = await free(), profile = fs.mkdtempSync(path.join(os.tmpdir(), 'web_shot_'));
fs.mkdirSync(out, { recursive: true });
const server = spawn('python3', ['-I', path.join(import.meta.dirname, 'serve_web.py'), folder, String(page)], { stdio: 'ignore' });
const chrome = spawn(process.env.CHROME || 'google-chrome', ['--headless=new', '--no-first-run', '--mute-audio', '--window-size=1600,900', '--use-angle=vulkan', '--enable-features=Vulkan',
  '--ignore-gpu-blocklist', `--user-data-dir=${profile}`, `--remote-debugging-port=${talk}`, 'about:blank'], { stdio: 'ignore' });
let failed = 0, still;
for (const [name, p] of [['python3', server], ['Chrome', chrome]]) p.on('error', e => { console.log(`${name} did not start: ${e.message}`); failed = 1; });
try {
  let tab;
  for (let i = 0; i < 50 && !tab && !failed; i++) { await sleep(300); try { tab = (await (await fetch(`http://127.0.0.1:${talk}/json`)).json()).find(t => t.type === 'page'); } catch { } }
  if (!tab) throw new Error('Chrome does not answer');
  const ws = new WebSocket(tab.webSocketDebuggerUrl); await new Promise((r, no) => { ws.onopen = r; ws.onerror = () => no(new Error('no connection to Chrome')); });
  let id = 0, lost = false; const open = new Map(), told = new Set();
  ws.onclose = () => { lost = true; for (const o of open.values()) o.no(new Error('Chrome closed or crashed')); };
  const send = (method, params = {}) => new Promise((r, no) => { if (lost) return no(new Error('Chrome closed or crashed')); open.set(++id, { r, no }); ws.send(JSON.stringify({ id, method, params })); });
  ws.onmessage = m => {
    const d = JSON.parse(m.data);
    if (d.id) { const o = open.get(d.id); open.delete(d.id); d.error ? o.no(new Error(d.error.message)) : o.r(d.result); return; }
    const thrown = d.method === 'Runtime.exceptionThrown' && d.params.exceptionDetails;
    const text = thrown ? 'PAGE ' + (thrown.exception?.description ?? thrown.text) : d.method === 'Runtime.consoleAPICalled' ? d.params.args.map(a => a.value ?? a.description).join(' ') : '';
    if ((thrown || /error|failed/i.test(text)) && !told.has(text)) { told.add(text); console.log(text.slice(0, 400)); }
  };
  let served = false;
  for (let i = 0; i < 30 && !served && server.exitCode === null; i++) { try { served = (await fetch(`http://127.0.0.1:${page}/`)).ok; } catch { } if (!served) await sleep(200); }
  if (!served || server.exitCode !== null) throw new Error('the web server does not answer');
  await send('Runtime.enable'); await send('Page.enable');
  const went = await send('Page.navigate', { url: `http://127.0.0.1:${page}/?${options}` });
  if (went.errorText) throw new Error('the page did not open: ' + went.errorText);
  const t0 = Date.now(); still = setInterval(() => send('Input.dispatchMouseEvent', { type: 'mouseMoved', x: 760, y: 420 }).catch(() => { }), 500);      // at the edge it would move the camera
  for (const s of seconds.map(Number).sort((a, b) => a - b)) {
    await sleep(Math.max(0, s * 1000 - (Date.now() - t0)));
    const shot = await send('Page.captureScreenshot', { format: 'png' }), to = path.join(out, `web_${s}.png`);
    fs.writeFileSync(to, Buffer.from(shot.data, 'base64')); console.log('saved', to);
  }
} catch (e) { console.log('FAILED: ' + e.message); failed = 1; }
clearInterval(still);
const gone = new Promise(r => chrome.exitCode !== null || failed ? r() : chrome.once('exit', r));
chrome.kill(); server.kill(); await Promise.race([gone, sleep(3000)]);
fs.rmSync(profile, { recursive: true, force: true, maxRetries: 5, retryDelay: 200 });      // the folder made above, nothing else
process.exit(failed);
