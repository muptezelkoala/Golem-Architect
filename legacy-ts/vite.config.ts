import { execSync } from 'node:child_process';
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { defineConfig, type Plugin } from 'vite';

const pkg = JSON.parse(readFileSync(new URL('./package.json', import.meta.url), 'utf8'));
const gitId = (): string => {
  try {
    const sha = execSync('git rev-parse --short=7 HEAD', { stdio: ['ignore', 'pipe', 'ignore'] }).toString().trim();
    const dirty = execSync('git status --porcelain --untracked-files=no', { stdio: ['ignore', 'pipe', 'ignore'] }).toString().trim() !== '';
    return `${sha}${dirty ? '+dev' : '-dev'}`;
  } catch {
    return 'dev';
  }
};
const buildId = process.env.GITHUB_SHA ? process.env.GITHUB_SHA.slice(0, 7) : gitId();

/**
 * Dev server only: POST /__bench?id=name writes the automatic benchmark result
 * (Game `?auto=1`, driven by tools/bench/tab.mjs) to docs/perf/data/<name>.json.
 */
function benchSink(): Plugin {
  const dir = new URL('./docs/perf/data/', import.meta.url);
  return {
    name: 'golem-bench-sink',
    apply: 'serve',
    configureServer(server) {
      server.middlewares.use('/__bench', (req, res) => {
        const id = new URL(req.url ?? '', 'http://x').searchParams.get('id') ?? '';
        if (req.method !== 'POST' || !/^[\w.-]{1,120}$/.test(id)) {
          res.statusCode = 400;
          res.end('bad request');
          return;
        }
        let body = '';
        req.on('data', (c) => (body += c));
        req.on('end', () => {
          try {
            JSON.parse(body);
            mkdirSync(dir, { recursive: true });
            writeFileSync(new URL(`${id}.json`, dir), body);
            res.end('ok');
          } catch {
            res.statusCode = 400;
            res.end('bad json');
          }
        });
      });
    },
  };
}

// base './' => relative asset paths: works on GitHub Pages (/repo/) and inside Capacitor.
export default defineConfig({
  base: './',
  define: {
    __APP_VERSION__: JSON.stringify(pkg.version),
    __BUILD_ID__: JSON.stringify(buildId),
  },
  plugins: [benchSink()],
  build: {
    target: 'es2022',
    chunkSizeWarningLimit: 1200,
  },
  server: { host: true },
});
