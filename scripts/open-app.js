// Local launcher: start the loopback server, then open the ready app.
import { spawn } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const root = fileURLToPath(new URL('..', import.meta.url));
const child = spawn(process.execPath, ['scripts/serve.js'], {
  cwd: root,
  env: { ...process.env, PORT: '5173' },
  stdio: ['inherit', 'pipe', 'inherit'],
});
const url = 'http://127.0.0.1:5173/';
let opened = false;
child.stdout.on('data', chunk => {
  process.stdout.write(chunk);
  if (opened || !String(chunk).includes(url)) return;
  opened = true;
  const [command, args] = process.platform === 'darwin'
    ? ['open', [url]]
    : process.platform === 'win32'
      ? ['cmd.exe', ['/d', '/c', 'start', '', url]]
      : ['xdg-open', [url]];
  const browser = spawn(command, args, { stdio: 'ignore' });
  browser.on('error', () => console.log(`Open ${url} in your browser.`));
});
child.on('error', error => {
  console.error(`Could not start Pantry Plan: ${error.message}`);
  process.exitCode = 1;
});
child.on('exit', code => { process.exitCode = code ?? 0; });
process.on('SIGINT', () => child.kill('SIGINT'));
process.on('SIGTERM', () => child.kill('SIGTERM'));
