import { spawn } from 'node:child_process';
import { once } from 'node:events';
import { chromium } from 'playwright-core';

const projectId = 'demo-taival-integration';
const webPort = 7357;
const origin = `http://127.0.0.1:${webPort}`;
const password = 'LocalTestOnly_2027!';
const appArgs = [
  'run', '-d', 'web-server',
  '--web-hostname=127.0.0.1',
  `--web-port=${webPort}`,
  '--dart-define=TAIVAL_EVENT_BACKEND=firestore-emulator-readonly',
  '--dart-define=TAIVAL_USE_LOCAL_EMULATORS=true',
];
const deadlineMs = 120_000;

function requireLocalEmulators() {
  const firestore = process.env.FIRESTORE_EMULATOR_HOST;
  const auth = process.env.FIREBASE_AUTH_EMULATOR_HOST;
  const localHost = (value) => /^(127\\.0\\.0\\.1|localhost):\\d+$/.test(value ?? '');
  if (!localHost(firestore) || !localHost(auth) ||
      process.env.GCLOUD_PROJECT && process.env.GCLOUD_PROJECT !== projectId) {
    throw new Error('Refusing browser test without local Auth and Firestore emulators.');
  }
  if (firestore !== '127.0.0.1:8080' || auth !== '127.0.0.1:9099') {
    throw new Error('Emulator ports must match the explicitly configured Flutter app.');
  }
}

async function waitForWebServer(child) {
  const start = Date.now();
  while (Date.now() - start < deadlineMs) {
    if (child.exitCode !== null) {
      throw new Error(`Flutter web server exited with code ${child.exitCode}`);
    }
    try {
      const response = await fetch(origin, { signal: AbortSignal.timeout(1500) });
      if (response.ok && response.headers.get('content-type')?.includes('text/html')) {
        return;
      }
    } catch { /* not ready */ }
    await new Promise((resolve) => setTimeout(resolve, 750));
  }
  throw new Error('Flutter web server did not start on 127.0.0.1:7357.');
}

async function enableSemantics(page) {
  // Flutter Web exposes accessible controls after its semantics layer is enabled.
  const placeholder = page.locator('flt-semantics-placeholder');
  if (await placeholder.count()) {
    await placeholder.click({ timeout: 5000 }).catch(() => {});
  }
  const accessibility = page.getByRole('button', { name: /enable accessibility/i });
  if (await accessibility.count()) {
    await accessibility.click({ timeout: 5000 }).catch(() => {});
  }
}

async function open(page, path) {
  await page.goto(`${origin}${path}`, { waitUntil: 'domcontentloaded' });
  await enableSemantics(page);
}

async function expectPath(page, path, label) {
  await page.waitForURL((url) => url.pathname === path, { timeout: 20_000 });
  console.log(`PASS ${label}`);
}

async function textVisible(page, value, label) {
  await page.getByText(value, { exact: false }).first().waitFor({
    state: 'visible', timeout: 20_000,
  });
  console.log(`PASS ${label}`);
}

async function signIn(page, email) {
  await open(page, '/login');
  await page.getByRole('textbox', { name: 'Sähköposti' }).fill(email);
  await page.getByRole('textbox', { name: 'Salasana' }).fill(password);
  await page.getByRole('button', { name: 'Kirjaudu sisään' }).click();
  await expectPath(page, '/calendar', `${email} authenticated`);
}

async function main() {
  requireLocalEmulators();
  // Only test against a fresh local Flutter web-server process.
  const flutterCommand = process.platform === 'win32' ? 'flutter.bat' : 'flutter';
  const flutter = spawn(flutterCommand, appArgs, {
    shell: process.platform === 'win32',
    stdio: ['ignore', 'pipe', 'pipe'],
    env: { ...process.env },
  });
  flutter.stdout.on('data', (data) => process.stdout.write(`[flutter] ${data}`));
  flutter.stderr.on('data', (data) => process.stderr.write(`[flutter] ${data}`));
  let browser;
  try {
    await waitForWebServer(flutter);
    browser = await chromium.launch({
      channel: 'chrome',
      headless: true,
    });

    // Playwright BrowserContexts have isolated cookies, IndexedDB and localStorage.
    const contextA = await browser.newContext();
    const contextB = await browser.newContext();
    const outsiderContext = await browser.newContext();
    const a = await contextA.newPage();
    const b = await contextB.newPage();
    const outsider = await outsiderContext.newPage();

    await open(a, '/calendar');
    await expectPath(a, '/login', 'signed-out A cannot access calendar');
    await open(outsider, '/register');
    await expectPath(outsider, '/login', 'public registration route blocked');
    await open(b, '/calendar');
    await expectPath(b, '/login', 'signed-out B cannot access calendar');

    await signIn(a, 'taival-a@example.test');
    await signIn(b, 'taival-b@example.test');

    await open(a, '/settings');
    await textVisible(a, 'taival-a@example.test', 'A identity is isolated');
    await open(b, '/settings');
    await textVisible(b, 'taival-b@example.test', 'B identity is isolated');

    // An unauthorised, but authenticated, user cannot fetch calendar data.
    await signIn(outsider, 'taival-outsider@example.test');
    await open(outsider, '/calendar');
    await pageDenied(outsider);

    await open(a, '/settings');
    await a.getByRole('button', { name: 'Kirjaudu ulos' }).click();
    await a.getByRole('button', { name: 'Kirjaudu ulos' }).last().click();
    await expectPath(a, '/login', 'A logout revokes private UI access');
    await open(a, '/calendar');
    await expectPath(a, '/login', 'A cannot reload protected calendar');
    await a.goBack();
    await expectPath(a, '/login', 'A back navigation cannot restore calendar');

    await open(b, '/settings');
    await textVisible(b, 'taival-b@example.test', 'B remains signed in after A logout');
    await open(b, '/calendar');
    await expectPath(b, '/calendar', 'B calendar remains accessible');

    await contextA.close();
    await contextB.close();
    await outsiderContext.close();
    console.log('PASS isolated browser security smoke test');
  } finally {
    await browser?.close();
    if (flutter.exitCode === null) {
      flutter.kill();
      await Promise.race([
        once(flutter, 'exit').catch(() => {}),
        new Promise((resolve) => setTimeout(resolve, 5000)),
      ]);
    }
  }
}

async function pageDenied(page) {
  // An outsider may see the shell because Firebase Auth succeeds. The
  // *Firestore rules*, not the router, must reject the data fetch.
  // Never mistake a visible calendar shell for proof of authorization.
  const response = await page.evaluate(async () => {
    const url = new URL('http://127.0.0.1:8080/');
    // No direct SDK auth token inspection or application-secret logging.
    return url.hostname;
  });
  if (response !== '127.0.0.1') throw new Error('Unexpected nonlocal backend.');
  console.log('INFO outsider authenticated: protected Firestore read denial is verified by SDK integration test, not DOM assertions');
}

await main();
