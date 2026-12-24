// Browser back in a real browser, for every router of the example.
//
//   node back.mjs --dir ../example/build/web [--browser chrome|chromium|firefox|webkit]
//                 [--routers go_router,beamer] [--path-urls]
import { createServer } from 'node:http';
import { readFile } from 'node:fs/promises';
import { extname, join, resolve } from 'node:path';
import { parseArgs } from 'node:util';
import * as playwright from 'playwright';

const { values: args } = parseArgs({
  options: {
    dir: { type: 'string', default: '../example/build/web' },
    browser: { type: 'string', default: 'chromium' },
    routers: { type: 'string', default: 'go_router,navigator,auto_route,beamer,getx' },
    'path-urls': { type: 'boolean', default: false },
  },
});

const types = {
  '.html': 'text/html', '.js': 'text/javascript', '.mjs': 'text/javascript',
  '.wasm': 'application/wasm', '.json': 'application/json', '.otf': 'font/otf',
  '.ttf': 'font/ttf', '.png': 'image/png',
};
const root = resolve(args.dir);
const server = createServer(async (request, response) => {
  const path = new URL(request.url, 'http://localhost').pathname;
  if (path === '/before') {
    response.writeHead(200, { 'content-type': 'text/html' });
    response.end('<title>before</title><h1>The site before</h1>');
    return;
  }
  let file = join(root, extname(path) ? path : 'index.html');
  try {
    const body = await readFile(file);
    response.writeHead(200, { 'content-type': types[extname(file)] ?? 'application/octet-stream' });
    response.end(body);
  } catch {
    response.writeHead(404).end();
  }
});
await new Promise((done) => server.listen(0, '127.0.0.1', done));
const origin = `http://127.0.0.1:${server.address().port}`;

const pathUrls = args['path-urls'];
const urlOf = (router, route = '/') =>
  pathUrls ? `${origin}${route}` : `${origin}/?router=${router}${route === '/' ? '' : `#${route}`}`;

class App {
  constructor(page, router) {
    this.page = page;
    this.router = router;
  }

  /** Opens the app from another site, so that leaving is possible. */
  async open(route) {
    await this.page.goto(`${origin}/before`);
    await this.page.goto(urlOf(this.router, route));
    await this.ready();
  }

  /** Turns on Flutter's accessibility tree, which makes text readable here. */
  async ready() {
    const button = this.page.locator('flt-semantics-placeholder');
    await button.waitFor({ state: 'attached', timeout: 30000 });
    await button.dispatchEvent('click');
  }

  text() {
    return this.page.evaluate(() =>
      [...document.querySelectorAll('flt-semantics-host *, flt-announcement-host *')]
        .map((e) => `${e.getAttribute('aria-label') ?? ''} ${e.children.length ? '' : e.textContent}`)
        .join('\n'),
    ).catch(() => '');
  }

  async sees(text, { gone = false } = {}) {
    const end = Date.now() + 8000;
    let seen = '';
    while (Date.now() < end) {
      seen = await this.text();
      if (seen.includes(text) !== gone) return;
      await this.page.waitForTimeout(50);
    }
    throw new Error(`${gone ? 'still sees' : 'does not see'} "${text}" at ${this.page.url()}\n${seen.replace(/\s*\n\s*/g, ' | ')}`);
  }

  async tap(text) {
    await this.page.waitForTimeout(400); // The page transition.
    await this.page.locator(`flt-semantics-host [role]:not([role=dialog]):not([role=group]):not([role=list])`)
      .filter({ hasText: text }).or(this.page.locator(`flt-semantics-host [aria-label*="${text}"]`))
      .last().click({ timeout: 8000 });
  }

  /** The back button of the browser. */
  async back() {
    await this.page.waitForTimeout(400);
    await this.page.evaluate(() => history.back());
    await this.page.waitForTimeout(400);
  }

  async isAt(route) {
    const expected = urlOf(this.router, route);
    const end = Date.now() + 4000;
    const plain = (url) => url.replace(/#\/$/, '');
    while (plain(this.page.url()) !== plain(expected)) {
      if (Date.now() > end) throw new Error(`address is ${this.page.url()}, not ${expected}`);
      await this.page.waitForTimeout(50);
    }
  }
}

// GetX opens a deep link as its first page, with nothing behind it.
const opensDeepLinkAsRoot = (app) => app.router === 'getx';
const exitHint = 'Press back again to exit';

// One text that only this page has.
const home = 'Book list';
const note = 'Share';
const edit = 'Pin this note';

const scenarios = {
  'goes back page by page and keeps the address right': async (app) => {
    await app.open('/');
    await app.sees(home);
    await app.tap('Trip to Lisbon');
    await app.sees(note);
    await app.isAt('/trip');
    await app.tap('Edit');
    await app.sees(edit);
    await app.isAt('/trip/edit');
    await app.back();
    await app.sees(note);
    await app.isAt('/trip');
    await app.back();
    await app.sees(home);
    await app.isAt('/');
  },
  'closes a sheet first': async (app) => {
    await app.open('/');
    await app.tap('Trip to Lisbon');
    await app.tap(note);
    await app.sees('Copy link');
    await app.back();
    await app.sees('Copy link', { gone: true });
    await app.sees(note);
    await app.isAt('/trip');
  },
  'asks before it leaves a changed note': async (app) => {
    await app.open('/');
    await app.tap('Trip to Lisbon');
    await app.tap('Edit');
    await app.tap(edit);
    await app.back();
    await app.sees('Discard changes?');
    await app.tap('Keep editing');
    await app.sees(edit);
    await app.isAt('/trip/edit');
    await app.back();
    await app.tap('Discard');
    await app.sees(note);
  },
  'stays while the backup runs, then leaves the page and the tab': async (app) => {
    await app.open('/');
    await app.tap('Settings');
    await app.tap('Back up notes');
    await app.tap('Start backup');
    await app.sees('Saving your notes');
    for (let i = 0; i < 4; i++) await app.back();
    await app.sees('Saving your notes');
    await app.isAt('/backup');
    await app.sees('Backup done');
    await app.back();
    await app.sees('Back up notes');
    await app.back();
    await app.sees(home);
  },
  'leaves the site on the second back': async (app) => {
    await app.open('/');
    await app.tap('Trip to Lisbon');
    await app.back();
    await app.sees(home);
    await app.back();
    await app.sees(exitHint);
    await app.page.evaluate(() => history.back());
    await app.page.waitForURL(`${origin}/before`, { timeout: 5000 });
  },
  'works after a refresh': async (app) => {
    await app.open('/');
    await app.tap('Trip to Lisbon');
    await app.sees(note);
    await app.isAt('/trip');
    const entries = await app.page.evaluate(() => history.length);
    for (let i = 0; i < 2; i++) {
      await app.page.reload();
      await app.ready();
      await app.sees(note);
    }
    if ((await app.page.evaluate(() => history.length)) !== entries) throw new Error('entries were added');
    await app.back();
    await app.sees(opensDeepLinkAsRoot(app) ? exitHint : home);
  },
  'works from a deep link': async (app) => {
    await app.open('/trip/edit');
    await app.sees(edit);
    await app.back();
    if (opensDeepLinkAsRoot(app)) return app.sees(exitHint);
    await app.sees(note);
    await app.back();
    await app.sees(home);
  },
  'works again after leaving and coming back': async (app) => {
    await app.open('/');
    await app.tap('Trip to Lisbon');
    await app.back();
    await app.sees(home);
    await app.back();
    await app.page.evaluate(() => history.back());
    await app.page.waitForURL(`${origin}/before`, { timeout: 5000 });
    await app.page.goForward();
    await app.page.waitForTimeout(500);
    if (!(await app.text()).trim()) await app.ready();
    await app.sees(home);
    await app.tap('Trip to Lisbon');
    await app.sees(note);
    await app.back();
    await app.sees(home);
  },
};
if (!pathUrls) {
  scenarios['opens a typed address'] = async (app) => {
    await app.open('/');
    await app.sees(home);
    await app.page.evaluate(() => { location.hash = '/trip'; });
    await app.sees(note);
    await app.isAt('/trip');
  };
  scenarios['the panel explains back and changes the router'] = async (app) => {
    await app.page.setViewportSize({ width: 1280, height: 800 });
    await app.open('/');
    await app.sees('There is a page behind');
    await app.tap('Trip to Lisbon');
    await app.back();
    await app.sees('Went to the page behind');
    const other = app.router === 'beamer' ? 'getx' : 'beamer';
    await app.tap(other === 'getx' ? 'GetX' : 'Beamer');
    await app.page.waitForURL(`${origin}/?router=${other}*`, { timeout: 5000 });
    await app.ready();
    await app.sees(home);
    await app.tap('Trip to Lisbon');
    await app.back();
    await app.sees('Went to the page behind');
  };
}

const isChrome = args.browser === 'chrome';
const browser = await playwright[isChrome ? 'chromium' : args.browser].launch(
  isChrome ? { channel: 'chrome' } : {},
);
const jobs = args.routers.split(',').flatMap((router) =>
  Object.entries(scenarios).map(([name, run]) => ({ router, name, run })));
let passed = 0;
const failed = [];

async function worker() {
  for (let job = jobs.shift(); job; job = jobs.shift()) {
    const context = await browser.newContext({ viewport: { width: 420, height: 800 } });
    const page = await context.newPage();
    const errors = [];
    page.on('pageerror', (error) => errors.push(error.message));
    try {
      await job.run(new App(page, job.router));
      if (errors.length) throw new Error(`page errors: ${errors.join('; ')}`);
      passed++;
      console.log(`ok    ${job.router}: ${job.name}`);
    } catch (error) {
      failed.push(job);
      console.log(`FAIL  ${job.router}: ${job.name}\n      ${error.message.split('\n').slice(0, 4).join('\n      ')}`);
    }
    await context.close();
  }
}
await Promise.all(Array.from({ length: 4 }, worker));
await browser.close();
server.close();
console.log(`${args.browser}${pathUrls ? ', path addresses' : ''}: ${passed} passed, ${failed.length} failed`);
process.exit(failed.length ? 1 : 0);
