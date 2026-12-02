// Measures time from process launch to: window shown, raw markdown visible in
// the editor, and preview rendered, for a file passed on the command line.
// Usage:  electron test/startup-timing.js [--session N] [--runs K]
//   --session N  seed the restored session with N extra heavy tabs first
const path = require('path'), fs = require('fs'), os = require('os');
const { app, BrowserWindow } = require('electron');

const argv = process.argv.slice(2);
const opt = (name, def) => { const i = argv.indexOf(name); return i >= 0 ? argv[i + 1] : def; };
const sessionTabs = parseInt(opt('--session', '0'), 10);
const phase = opt('--phase', 'measure');
const profile = opt('--profile', fs.mkdtempSync(path.join(os.tmpdir(), 'jade-startup-')));
app.setPath('userData', profile);

const launchMs = Date.now() - process.uptime() * 1000;
const fixtureDir = path.join(os.tmpdir(), 'jade-startup-fixtures');
fs.mkdirSync(fixtureDir, { recursive: true });

function heavyDoc(i) {
  let s = `# Document ${i}\n\nIntro paragraph with $E = mc^2$ inline math.\n\n`;
  for (let k = 0; k < 40; k++) {
    s += `## Section ${k}\n\n${'Lorem ipsum dolor sit amet, consectetur adipiscing elit. '.repeat(8)}\n\n`;
    s += `$$\\int_0^\\infty e^{-x^2} dx = \\frac{\\sqrt{\\pi}}{2}$$\n\n`;
    s += '```python\ndef f(x):\n    return x * 2\n```\n\n';
    if (k % 8 === 0) s += '```mermaid\nflowchart LR\n  A[Start] --> B{Check}\n  B -->|yes| C[Done]\n  B -->|no| A\n```\n\n';
    s += '| a | b | c |\n|---|---|---|\n| 1 | 2 | 3 |\n\n';
  }
  return s;
}
const target = path.join(fixtureDir, 'target.md');
fs.writeFileSync(target, heavyDoc('target'));
const sessionFiles = [];
for (let i = 0; i < sessionTabs; i++) {
  const p = path.join(fixtureDir, `session-${i}.md`);
  fs.writeFileSync(p, heavyDoc(i));
  sessionFiles.push(p);
}

// main.js reads the file to open from process.argv
process.argv = [process.argv[0], process.argv[1], ...(phase === 'measure' ? [target] : [])];
require(process.env.JADE_MAIN || path.join(__dirname, '..', 'main.js'));

const marks = {};
const mark = (k) => { if (!(k in marks)) marks[k] = Date.now() - launchMs; };
const sleep = ms => new Promise(r => setTimeout(r, ms));

app.on('browser-window-created', (_, w) => {
  w.once('show', () => mark('window shown'));
  w.webContents.once('did-finish-load', () => mark('did-finish-load'));
});

app.whenReady().then(async () => {
  mark('app ready');
  let win; for (let i = 0; i < 500 && !(win = BrowserWindow.getAllWindows()[0]); i++) await sleep(5);
  const wc = win.webContents;

  if (phase === 'seed') {
    for (let i = 0; i < 400; i++) { if (await wc.executeJavaScript('!!document.body').catch(() => false)) break; await sleep(20); }
    await wc.executeJavaScript(`localStorage.setItem('jade-session-tabs', ${JSON.stringify(JSON.stringify(sessionFiles))}); localStorage.setItem('jade-session-active', '0'); true`);
    await sleep(300);
    app.exit(0);
    return;
  }

  const needle = 'Document target';
  const deadline = Date.now() + 30000;
  while (Date.now() < deadline && !('preview rendered' in marks)) {
    const s = await wc.executeJavaScript(`(() => {
      const ed = document.querySelector('#boot-raw') || document.querySelector('#editor-pane .cm-content');
      const cm = document.querySelector('#editor-pane .cm-content');
      const pv = document.getElementById('preview-content');
      return {
        raw: !!(ed && ed.textContent.includes(${JSON.stringify(needle)})),
        cm: !!(cm && cm.textContent.includes(${JSON.stringify(needle)})),
        spinner: !!document.querySelector('.preview-loading'),
        preview: !!(pv && pv.querySelector('h1') && pv.textContent.includes(${JSON.stringify(needle)}) && pv.querySelector('.katex')),
      };
    })()`).catch(() => ({}));
    if (s.raw) mark('raw markdown visible');
    if (s.cm) mark('editor (CodeMirror) ready');
    if (s.spinner) mark('rendering spinner visible');
    if (s.preview) mark('preview rendered');
    await sleep(10);
  }

  const order = ['app ready', 'did-finish-load', 'window shown', 'rendering spinner visible', 'raw markdown visible', 'editor (CodeMirror) ready', 'preview rendered'];
  console.log(`session tabs: ${sessionTabs}`);
  for (const k of order) console.log(`  ${k.padEnd(26)} ${k in marks ? String(Math.round(marks[k])).padStart(6) + ' ms' : '   (never)'}`);
  app.exit(0);
});
