// Phase 0: paint the requested file as plain text with a rendering spinner on
// the first frame, then load the full editor bundle. app.js picks up the file
// from window.__jadeBoot and replaces the plain-text view with CodeMirror.
(function () {
  document.body.classList.add('booting');
  try {
    const theme = localStorage.getItem('jade-theme');
    if (theme) document.documentElement.setAttribute('data-theme', theme);
    const mode = localStorage.getItem('jade-view-mode');
    if (mode === 'editor' || mode === 'preview') document.body.classList.add('view-' + mode);
  } catch (_) {}

  function showRaw(file) {
    if (!file || file.content == null) return;
    const pre = document.createElement('pre');
    pre.id = 'boot-raw';
    pre.textContent = file.content;
    document.getElementById('editor-pane').appendChild(pre);

    const name = file.path.split(/[\\/]/).pop();
    document.getElementById('status-file').textContent = name;
    document.title = name + ' - Jade';

    document.getElementById('preview-content').innerHTML =
      '<div class="preview-loading"><div class="preview-spinner"></div><span>Rendering…</span></div>';
  }

  function loadBundle() {
    const s = document.createElement('script');
    s.type = 'module';
    s.src = '../dist/bundle.js';
    document.body.appendChild(s);
  }

  window.__jadeBoot = window.jade.getInitialFile()
    .catch(() => null)
    .then((file) => { showRaw(file); return file; });

  // Load the bundle only after the plain-text view has had a frame to paint.
  window.__jadeBoot.then(() => requestAnimationFrame(() => setTimeout(loadBundle, 0)));
})();
