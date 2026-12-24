// The real back button of Android, on a running device or emulator.
//
//   node android.mjs --apk ../example/build/app/outputs/flutter-apk/app-debug.apk [--adb adb]
import { execFileSync } from 'node:child_process';
import { parseArgs } from 'node:util';

const { values: args } = parseArgs({
  options: {
    apk: { type: 'string', default: '../example/build/app/outputs/flutter-apk/app-debug.apk' },
    adb: { type: 'string', default: 'adb' },
  },
});
const app = 'dev.alisinaee.back_button_handler_example';
const adb = (...command) => execFileSync(args.adb, command, { encoding: 'utf8', maxBuffer: 1 << 26 });
const sleep = (ms) => new Promise((done) => setTimeout(done, ms));

/** The texts on the screen, with the middle of each. */
function screen() {
  try {
    const xml = adb('exec-out', 'uiautomator', 'dump', '/dev/tty');
    return [...xml.matchAll(/<node [^>]*>/g)].flatMap(([node]) => {
      const text = `${/ text="([^"]*)"/.exec(node)[1]} ${/content-desc="([^"]*)"/.exec(node)[1]}`.trim();
      const [, x1, y1, x2, y2] = /bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"/.exec(node).map(Number);
      return text ? [{ text, x: (x1 + x2) >> 1, y: (y1 + y2) >> 1 }] : [];
    });
  } catch {
    return [];
  }
}

async function find(text) {
  let seen = [];
  for (const end = Date.now() + 30000; Date.now() < end; await sleep(300)) {
    seen = screen();
    const node = seen.find((n) => n.text === text) ?? seen.find((n) => n.text.includes(text));
    if (node) return node;
  }
  throw new Error(`does not see "${text}", but: ${seen.map((n) => n.text.replace(/&#10;|\n/g, ' ')).join(' | ')}`);
}
async function tap(text) {
  const { x, y } = await find(text);
  adb('shell', 'input', 'tap', `${x}`, `${y}`);
  await sleep(700);
}
async function back() {
  adb('shell', 'input', 'keyevent', 'KEYCODE_BACK');
  await sleep(700);
}
const isOpen = () => /(topResumedActivity|mResumedActivity|ResumedActivity).*back_button_handler_example/
  .test(adb('shell', 'dumpsys', 'activity', 'activities'));
function expect(condition, message) {
  if (!condition) throw new Error(message);
}

adb('install', '-r', args.apk);
adb('shell', 'am', 'force-stop', app);
adb('shell', 'am', 'start', '-W', '-n', `${app}/.MainActivity`);

try {
  await find('Book list');

  await tap('Settings');
  await tap('Back up notes');
  await tap('Start backup');
  await back();
  await back();
  await find('Backup done');
  console.log('ok    stays while the backup runs');
  await back();
  await find('Back up notes');
  await back();
  await find('Book list');
  console.log('ok    leaves the page, then the tab');

  await tap('Trip to Lisbon');
  await tap('Share');
  await find('Copy link');
  await back();
  await find('Edit');
  console.log('ok    closes a sheet first');

  await tap('Edit');
  await tap('Pin this note');
  await back();
  await find('Discard changes?');
  await tap('Discard');
  await find('Edit');
  console.log('ok    asks before it leaves a changed note');

  await back();
  await find('Book list');
  await back();
  await sleep(2500); // Longer than the window for the second back.
  await back();
  expect(isOpen(), 'one back closed the app');
  adb('shell', 'input', 'keyevent', 'KEYCODE_BACK');
  await sleep(1500);
  expect(!isOpen(), 'two backs did not close the app');
  console.log('ok    closes on the second back');
} catch (error) {
  console.log(`FAIL  ${error.message}`);
  process.exit(1);
}
