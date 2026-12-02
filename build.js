const esbuild = require('esbuild');
const path = require('path');
const fs = require('fs');

// Chunk names carry content hashes, so clear old ones before each build.
fs.rmSync(path.join(__dirname, 'dist', 'chunks'), { recursive: true, force: true });

esbuild.build({
  entryPoints: { bundle: path.join(__dirname, 'renderer', 'app.js') },
  bundle: true,
  outdir: path.join(__dirname, 'dist'),
  chunkNames: 'chunks/[name]-[hash]',
  splitting: true,
  platform: 'browser',
  format: 'esm',
  minify: true,
  sourcemap: true,
  define: {
    'process.env.NODE_ENV': '"production"',
  },
}).then(() => {
  // Copy KaTeX CSS and fonts to dist/ for packaging
  const katexDist = path.join(__dirname, 'node_modules', 'katex', 'dist');
  fs.copyFileSync(path.join(katexDist, 'katex.min.css'), path.join(__dirname, 'dist', 'katex.min.css'));
  const fontsDir = path.join(__dirname, 'dist', 'fonts');
  if (!fs.existsSync(fontsDir)) fs.mkdirSync(fontsDir, { recursive: true });
  for (const f of fs.readdirSync(path.join(katexDist, 'fonts'))) {
    if (f.endsWith('.woff2')) {
      fs.copyFileSync(path.join(katexDist, 'fonts', f), path.join(fontsDir, f));
    }
  }
  console.log('Build complete: dist/bundle.js + KaTeX assets');
}).catch((err) => {
  console.error('Build failed:', err);
  process.exit(1);
});
