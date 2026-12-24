// Makes the pictures of the README: node screenshots.mjs <url of the example>
import { chromium } from 'playwright';

const url = process.argv[2];
const browser = await chromium.launch({ channel: 'chrome' });
const page = await browser.newPage({ viewport: { width: 360, height: 640 }, deviceScaleFactor: 2 });
const at = (x, y) => page.mouse.click(x, y).then(() => page.waitForTimeout(700));
const save = (name) => page.screenshot({ path: `../screenshots/${name}.png` });
const back = () => page.evaluate(() => history.back()).then(() => page.waitForTimeout(700));

await page.goto(url);
await page.waitForTimeout(2500);
await save('home');
await at(120, 175); // Details
await at(120, 95); // Edit form
await at(120, 85); // I changed something
await back();
await save('confirm');
await browser.close();
const other = await chromium.launch({ channel: 'chrome' });
const first = await other.newPage({ viewport: { width: 360, height: 640 }, deviceScaleFactor: 2 });
await first.goto(url);
await first.waitForTimeout(2500);
await first.evaluate(() => history.back());
await first.waitForTimeout(700);
await first.screenshot({ path: '../screenshots/exit.png' });
await other.close();
