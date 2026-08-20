// Local test harness for the Levelsio MVP.
// Serves dist/ statically, routes dynamic paths to the api/index.js wrapper.
const http = require('http');
const fs = require('fs');
const path = require('path');
const handler = require('./dist/api/index.js');

const ROOT = path.join(__dirname, 'dist');
const MIME = { '.html': 'text/html', '.js': 'application/javascript', '.css': 'text/css' };

const server = http.createServer((req, res) => {
  const url = new URL(req.url, `http://${req.headers.host}`);
  const pathname = url.pathname;

  // Dynamic routes → wrapper
  if (pathname.startsWith('/api/') || pathname.startsWith('/c/') || pathname.startsWith('/edit/')) {
    // Collect body for POST
    let body = '';
    req.on('data', (c) => (body += c));
    req.on('end', () => {
      req.body = body;
      // Adapt raw node res to Vercel's res API (.status/.json/.send/.end)
      const r = Object.assign(res, {
        status(code) { res.statusCode = code; return r; },
        json(obj) { res.setHeader('Content-Type', 'application/json'); res.end(JSON.stringify(obj)); return r; },
        send(body) { res.end(body); return r; },
      });
      handler(req, r);
    });
    return;
  }

  // Static from dist/
  let file = pathname === '/' ? '/index.html' : pathname;
  const full = path.join(ROOT, file);
  if (full.startsWith(ROOT) && fs.existsSync(full) && fs.statSync(full).isFile()) {
    res.setHeader('Content-Type', MIME[path.extname(full)] || 'text/plain');
    fs.createReadStream(full).pipe(res);
  } else {
    res.statusCode = 404;
    res.end('Not found');
  }
});

const PORT = process.env.PORT || 3000;
server.listen(PORT, () => console.log(`→ http://localhost:${PORT}`));
