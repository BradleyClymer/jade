// Checks the pieces that now load on demand still work, and that a file passed
// on the command line stays the active tab after the session is restored.
// Usage:  electron test/lazy-load.js
const path = require('path'), fs = require('fs'), os = require('os');
const { app, BrowserWindow } = require('electron');

const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'jade-lazy-'));
app.setPath('userData', path.join(dir, 'profile'));
const write = (name, text) => { const p = path.join(dir, name); fs.writeFileSync(p, text); return p; };
const cliFile = write('clicked.md', '# Clicked\n\n```mermaid\nflowchart LR\n  A --> B\n```\n');
const sessionA = write('a.md', '# A\n');
const sessionB = write('b.md', '# B\n');
const pyFile = write('code.py', 'def f(x):\n    return x * 2\n');

const phase = process.argv.includes('--seed') ? 'seed' : 'check';
process.argv = [process.argv[0], process.argv[1], ...(phase === 'check' ? [cliFile] : [])];
require(process.env.JADE_MAIN || path.join(__dirname, '..', 'main.js'));

const sleep = ms => new Promise(r => setTimeout(r, ms));
app.whenReady().then(async () => {
  let win; for (let i = 0; i < 100 && !(win = BrowserWindow.getAllWindows()[0]); i++) await sleep(50);
  const wc = win.webContents;
  for (let i = 0; i < 200; i++) { if (await wc.executeJavaScript('!!(window.app && window.app.editor)').catch(() => false)) break; await sleep(50); }

  // Seed a session, then reload the page so restore runs with the CLI file present.
  await wc.executeJavaScript(`localStorage.setItem('jade-session-tabs', ${JSON.stringify(JSON.stringify([sessionA, sessionB]))}); localStorage.setItem('jade-session-active', '0'); true`);
  await sleep(200);

  const results = await wc.executeJavaScript(`(async () => {
    const out = [];
    const check = (name, ok, detail) => out.push({ name, ok: !!ok, detail });
    const app = window.app;
    const names = () => app.tabs.map(t => t.name);

    // Clicked file: active, after the restored tabs (this window was opened with it before the seed,
    // so emulate a fresh start by running restore again with a boot file).
    app.tabs = []; app.activeTabIndex = -1; app.editorTab = null;
    window.__jadeBoot = Promise.resolve({ path: ${JSON.stringify(cliFile)}, content: '# Clicked\\n\\n\`\`\`mermaid\\nflowchart LR\\n  A --> B\\n\`\`\`\\n' });
    await app.restoreSession();
    check('restored tabs then clicked file', JSON.stringify(names()) === JSON.stringify(['a.md', 'b.md', 'clicked.md']), JSON.stringify(names()));
    check('clicked file is active', app.tabs[app.activeTabIndex] && app.tabs[app.activeTabIndex].name === 'clicked.md', app.activeTabIndex);
    check('editor shows clicked file', app.editor.state.doc.toString().startsWith('# Clicked'));
    check('background tabs not loaded', app.tabs[0].editorState === null);
    check('boot view removed', !document.getElementById('boot-raw'));

    // The merge window finds its tab by id, so every tab needs a distinct one
    const ids = app.tabs.map(t => t.id);
    check('tabs have distinct ids', ids.every(id => id != null) && new Set(ids).size === ids.length, JSON.stringify(ids));

    // Autosave must not write an unvisited tab (it has no editor state yet)
    await app.autoSave();
    const onDisk = await window.jade.readFile(${JSON.stringify(sessionA)});
    check('autosave leaves unvisited tab on disk', onDisk.success && onDisk.content === '# A\\n', JSON.stringify(onDisk.content));

    // Mermaid loads on demand
    for (let i = 0; i < 100 && !document.querySelector('#preview-content svg'); i++) await new Promise(r => setTimeout(r, 50));
    check('mermaid diagram rendered', !!document.querySelector('#preview-content pre.mermaid svg, #preview-content svg'));

    // Switching to a background tab loads it
    app.switchToTab(0);
    await new Promise(r => setTimeout(r, 300));
    check('background tab loads on switch', app.editor.state.doc.toString() === '# A\\n' && document.querySelector('#preview-content h1')?.textContent === 'A');

    // Python grammar is a separate chunk
    await app.openFile(${JSON.stringify(pyFile)});
    let styled = false;
    for (let i = 0; i < 60 && !styled; i++) {
      await new Promise(r => setTimeout(r, 50));
      styled = [...document.querySelectorAll('#editor-pane .cm-line span')].some(s => s.textContent === 'def');
    }
    check('python grammar loaded', styled);

    // Collaboration stack loads on demand
    await app.startCollabSession();
    check('collab session started', app.collabActive && !!app.collabProvider);
    app.leaveCollabSession();
    check('collab session left', !app.collabActive);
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
