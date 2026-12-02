// Checks block math in its one-line and multi-line forms renders without
// swallowing the text that follows it.
// Usage:  electron test/math-block.js
const path = require('path'), fs = require('fs'), os = require('os');
const { app, BrowserWindow } = require('electron');
const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'jade-math-'));
app.setPath('userData', path.join(dir, 'profile'));
require(process.env.JADE_MAIN || path.join(__dirname, '..', 'main.js'));

const doc = [
  '# Math',
  '',
  '$$\\int_0^\\infty e^{-x^2} dx = \\frac{\\sqrt{\\pi}}{2}$$',
  '',
  'After one-line block.',
  '',
  '$$',
  'a^2 + b^2 = c^2',
  '$$',
  '',
  'After fenced block.',
  '',
  '$$ x = 1',
  'y = 2 $$',
  '',
  'After mixed block.',
  '',
].join('\n');

const sleep = ms => new Promise(r => setTimeout(r, ms));
app.whenReady().then(async () => {
  let win; for (let i = 0; i < 100 && !(win = BrowserWindow.getAllWindows()[0]); i++) await sleep(50);
  const wc = win.webContents;
  for (let i = 0; i < 200; i++) { if (await wc.executeJavaScript('!!(window.app && window.app.editor)').catch(() => false)) break; await sleep(50); }
  const file = path.join(dir, 'math.md');
  fs.writeFileSync(file, doc);

  const results = await wc.executeJavaScript(`(async () => {
    const out = [];
    const check = (name, ok, detail) => out.push({ name, ok: !!ok, detail });
    await window.app.openFile(${JSON.stringify(file)});
    await new Promise(r => setTimeout(r, 500));
    const pv = document.getElementById('preview-content');
    const blocks = pv.querySelectorAll('.katex-block');
    check('three display blocks', blocks.length === 3, blocks.length);
    check('no KaTeX errors', !pv.querySelector('.katex-error'), pv.querySelector('.katex-error')?.textContent);
    const paras = [...pv.querySelectorAll('p')].map(p => p.textContent.trim());
    for (const t of ['After one-line block.', 'After fenced block.', 'After mixed block.']) {
      check('paragraph kept: ' + t, paras.includes(t), JSON.stringify(paras));
    }
    const mixed = blocks[2] && blocks[2].querySelector('annotation');
    check('mixed block keeps both lines', mixed && /x = 1/.test(mixed.textContent) && /y = 2/.test(mixed.textContent), mixed && mixed.textContent);
    return out;
  })()`);

  let failed = 0;
  for (const r of results) {
    console.log(`${r.ok ? 'PASS' : 'FAIL'} ${r.name}${r.ok || r.detail === undefined ? '' : '   ' + r.detail}`);
    if (!r.ok) failed++;
  }
  console.log(failed ? `\n${failed} failed` : '\nall passed');
  app.exit(failed ? 1 : 0);
});
