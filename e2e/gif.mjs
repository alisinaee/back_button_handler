// Records the GIF of the README from the real demo:
//
//   (cd example && flutter build web --no-web-resources-cdn)
//   node gif.mjs <folder for the frames> && python3 gif.py <folder> ../screenshots/demo.gif
//
// The browser toolbar is drawn, because a page cannot record the real one. Its
// arrow calls history.back(), and the address is that of the demo without the `#`.
import { createServer } from 'node:http';
import { mkdir, readFile, writeFile } from 'node:fs/promises';
import { extname, join } from 'node:path';
import { chromium } from 'playwright';

const out = process.argv[2];
const types = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.json': 'application/json' };
const toolbar = `<!doctype html><style>
  body { margin: 0; font: 15px system-ui; background: #dfe5e3; color: #1b2524 }
  header { height: 52px; display: flex; align-items: center; gap: 12px; padding: 0 16px }
  #back { width: 36px; height: 36px; border-radius: 50%; display: grid; place-items: center }
  #back.on { background: #0f766e; color: #fff }
  #address { flex: 1; background: #fff; border-radius: 18px; padding: 8px 16px }
  iframe { border: 0; width: 1000px; height: 680px; display: block }
</style><header><div id="back"><svg width="20" height="20" fill="none" stroke="currentColor" stroke-width="2"
  stroke-linecap="round" stroke-linejoin="round"><path d="M16 10H4M9 5l-5 5 5 5"/></svg></div>
  <div id="address"></div></header><iframe src="/app/"></iframe>`;
const server = createServer(async (request, response) => {
  const path = new URL(request.url, 'http://localhost').pathname;
  if (path === '/') return response.setHeader('content-type', 'text/html').end(toolbar);
  try {
    const file = path === '/app/' ? 'index.html' : path.replace('/app/', '');
    let body = await readFile(join('../example/build/web', file));
    if (file === 'index.html') body = `${body}`.replace(/<base href="[^"]*">/, '<base href="/app/">');
    response.setHeader('content-type', types[extname(file)] ?? 'application/octet-stream').end(body);
  } catch {
    response.writeHead(404).end();
  }
});
await new Promise((done) => server.listen(0, '127.0.0.1', done));

const browser = await chromium.launch({ channel: 'chrome' });
const page = await browser.newPage({ viewport: { width: 1000, height: 732 } });
await mkdir(out, { recursive: true });
const frames = [];
async function frame(ms) {
  await page.evaluate(() => {
    const { hash } = document.querySelector('iframe').contentWindow.location;
    document.querySelector('#address').textContent = `your-app.com/${hash.replace(/^#\/?/, '')}`;
  });
  const name = `${String(frames.length).padStart(3, '0')}.png`;
  await page.screenshot({ path: join(out, name) });
  frames.push([name, ms]);
}
/** Some frames of the movement, then a still. */
async function show(ms) {
  for (let i = 0; i < 3; i++) await frame(90);
  await page.waitForTimeout(450);
  await frame(ms);
}
async function tap(x, y, ms = 900) {
  await page.mouse.click(x, y);
  await show(ms);
}
async function back(ms = 1700) {
  await page.evaluate(() => document.querySelector('#back').classList.add('on'));
  await frame(450);
  await page.evaluate(() => document.querySelector('iframe').contentWindow.history.back());
  await page.waitForTimeout(60);
  await page.evaluate(() => document.querySelector('#back').classList.remove('on'));
  await show(ms);
}

await page.goto(`http://127.0.0.1:${server.address().port}/`);
await page.waitForTimeout(4000);
// The phone: its left edge and top, in the page.
const x = Number(process.argv[3] ?? 566), y = 84;
await frame(1200);
await tap(x + 100, y + 86); // Trip to Lisbon
await tap(x + 366, y + 28); // Share
await back(); // Rule 1
await tap(x + 330, y + 572); // Edit
await tap(x + 350, y + 202); // Pin this note
await back(); // Rule 2
await tap(x + 285, y + 346); // Discard
await back(); // Rule 3
await back(2200); // Rule 4
await writeFile(join(out, 'frames.json'), JSON.stringify(frames));
await browser.close();
server.close();
