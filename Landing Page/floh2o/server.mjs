import http from 'node:http';
import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.join(path.dirname(fileURLToPath(import.meta.url)), 'dist');
const types = { '.html': 'text/html; charset=utf-8', '.css': 'text/css', '.js': 'text/javascript', '.png': 'image/png', '.svg': 'image/svg+xml', '.ttf': 'font/ttf' };
const server = http.createServer(async (request, response) => {
  try {
    const pathname = decodeURIComponent(new URL(request.url, 'http://localhost').pathname);
    const filename = path.resolve(root, '.' + (pathname === '/' ? '/index.html' : pathname));
    if (!filename.startsWith(root + path.sep)) { response.writeHead(403).end(); return; }
    const content = await fs.readFile(filename);
    response.writeHead(200, { 'Content-Type': types[path.extname(filename)] || 'application/octet-stream', 'X-Content-Type-Options': 'nosniff' });
    response.end(content);
  } catch { response.writeHead(404).end('Not found'); }
});

let port = 4173;
server.on('error', error => {
  if (error.code === 'EADDRINUSE' && port < 4183) {
    port++;
    server.listen(port, '127.0.0.1');
    return;
  }
  console.error(`Could not start the preview: ${error.message}`);
  process.exitCode = 1;
});
server.on('listening', () => {
  console.log(`FloH2O preview at http://127.0.0.1:${port}`);
  console.log('Keep this terminal open. Press Ctrl+C to stop.');
});
server.listen(port, '127.0.0.1');
