import { readFileSync } from 'node:fs';
import { initializeTestEnvironment } from '@firebase/rules-unit-testing';
import { doc, getDoc, setDoc } from 'firebase/firestore';
import { spawn } from 'node:child_process';
import { once } from 'node:events';
import { createServer } from 'node:net';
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
const probeTitle = 'Taival PRIVATE CACHE PROBE browser emulator only';
function formatDate(date) {
  return `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, '0')}-${String(date.getDate()).padStart(2, '0')}`;
}


function requireLocalEmulators() {
  const firestore = process.env.FIRESTORE_EMULATOR_HOST;
  const auth = process.env.FIREBASE_AUTH_EMULATOR_HOST;
  if ((process.env.GCLOUD_PROJECT && process.env.GCLOUD_PROJECT !== projectId) ||
      (process.env.GCLOUD_PROJECT_ID && process.env.GCLOUD_PROJECT_ID !== projectId)) {
    throw new Error('Refusing browser test without local Auth and Firestore emulators.');
  }
  if (firestore !== '127.0.0.1:8080' || auth !== '127.0.0.1:9099') {
    throw new Error('Emulator ports must match the explicitly configured Flutter app.');
  }
}

// Refuse to visit a previous test run's server. This check is intentionally
// performed before launching Flutter: port conflicts are a setup failure,
// never a passing authentication test.
async function assertPortAvailable() {
  const server = createServer();
  try {
    await new Promise((resolve, reject) => {
      server.once('error', reject);
      server.listen(webPort, '127.0.0.1', resolve);
    });
  } catch (error) {
    throw new Error(
      `Port ${webPort} is unavailable (${error.code ?? error}). ` +
      'Close the previous Flutter test web server before retrying.',
    );
  } finally {
    if (server.listening) {
      await new Promise((resolve) => server.close(resolve));
    }
  }
}

async function waitForWebServer(child, state) {
  const start = Date.now();
  while (Date.now() - start < deadlineMs) {
    if (state.startupError || child.exitCode !== null) {
      throw new Error(
        `Flutter web server failed: ${state.startupError ?? 'exit code ' + child.exitCode}`,
      );
    }
    // Never connect a browser merely because *something* answers on the port.
    // Wait until this particular Flutter process reports it started.
    if (state.ready) {
      try {
        const response = await fetch(origin, {
          signal: AbortSignal.timeout(1500),
        });
        if (response.ok &&
            response.headers.get('content-type')?.includes('text/html')) {
          return;
        }
      } catch { /* Flutter still warming up */ }
    }
    await new Promise((resolve) => setTimeout(resolve, 750));
  }
  throw new Error('Current Flutter process did not become ready on 127.0.0.1:7357.');
}

async function stopFlutterTree(child) {
  if (child.exitCode !== null) return;
  if (process.platform === 'win32' && child.pid) {
    const killer = spawn('taskkill.exe', ['/PID', String(child.pid), '/T', '/F'], {
      stdio: 'ignore',
    });
    await once(killer, 'exit').catch(() => {});
  } else {
    child.kill('SIGTERM');
  }
  await Promise.race([
    once(child, 'exit').catch(() => {}),
    new Promise((resolve) => setTimeout(resolve, 5000)),
  ]);
}

// Trusted local emulator fixture only. Browser clients never receive
// admin privileges or approval document read access.
async function seedVisiblePrivateEvent() {
  const env = await initializeTestEnvironment({
    projectId,
    firestore: {
      rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8'),
    },
  });
  try {
    await env.withSecurityRulesDisabled(async (admin) => {
      const now = new Date();
      const next = new Date(now.getFullYear(), now.getMonth(), now.getDate() + 1);
      const db = admin.firestore();
      await setDoc(doc(db, 'calendars', 'shared', 'events', 'browser-cache-probe'), {
        title: probeTitle,
        description: null,
        start: null, end: null,
        startDate: formatDate(now),
        endDate: formatDate(next),
        category: 'shared',
        isAllDay: true,
        createdBy: 'emulator-admin-fixture',
        updatedBy: 'emulator-admin-fixture',
        createdAt: new Date(),
        updatedAt: new Date(),
        schemaVersion: 1,
        revision: 1,
      });
    });
  } finally {
    await env.cleanup();
  }
}

async function probeVisible(page) {
  return page.getByText(probeTitle, { exact: true })
    .filter({ visible: true }).first().isVisible().catch(() => false);
}

async function revokeSecondUserApproval() {
  const env = await initializeTestEnvironment({
    projectId,
    firestore: {
      rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8'),
    },
  });
  try {
    await env.withSecurityRulesDisabled(async (admin) => {
      const db = admin.firestore();
      const approvalRef = doc(db, '_internal', 'approvedUsers');
      const original = await getDoc(approvalRef);
      if (!original.exists()) {
        throw new Error('Emulator approval fixture is missing.');
      }
      const { userAUid, userBUid } = original.data();
      if (typeof userAUid !== 'string' || typeof userBUid !== 'string' ||
          userAUid === userBUid) {
        throw new Error('Invalid original approval fixture.');
      }
      await setDoc(approvalRef, {
        userAUid,
        userBUid: 'replacement-uid-emulator-only',
      });
    });
  } finally {
    await env.cleanup();
  }
}

async function enableSemantics(page) {
  // Flutter CanvasKit does not expose its widgets to Chrome accessibility
  // until the user-gesture-gated "Enable accessibility" control is pressed.
  // An attached flt-semantics-placeholder is NOT proof semantics are enabled.
  const button = page.getByRole('button', { name: /enable accessibility/i });
  try {
    await button.waitFor({ state: 'visible', timeout: 15_000 });
    // Flutter deliberately positions this screen-reader opt-in outside
    // the visual viewport. Playwright's pointer click cannot reach it.
    // Trigger its DOM click handler directly; do not skip the assertion
    // that the opt-in actually disappeared.
    await button.evaluate((element) => element.click());
    await button.waitFor({ state: 'hidden', timeout: 10_000 });
    await page.locator('flt-semantics').first().waitFor({
      state: 'attached', timeout: 10_000,
    });
    console.log('BROWSER_ACCESSIBILITY enabled');
  } catch (error) {
    // When semantics was enabled automatically, the button can be absent.
    // In that case the Flutter semantics tree must already exist.
    const tree = page.locator('flt-semantics');
    if (await tree.count() && await tree.first().isVisible()) {
      console.log('BROWSER_ACCESSIBILITY already enabled');
      return;
    }
    const snapshot = await page.locator('body').ariaSnapshot()
      .catch(() => '[no ARIA snapshot]');
    throw new Error(
      'Could not enable Flutter Web accessibility. ' +
      `URL=${page.url()}; ARIA=${snapshot.slice(0, 1000)}; ${error}`,
    );
  }
}

async function open(page, path) {
  const response = await page.goto(`${origin}${path}`, {
    waitUntil: 'domcontentloaded',
  });
  const status = response?.status();
  if (status !== 200) {
    throw new Error(
      `Unexpected HTTP ${status} for ${path}; current URL=${page.url()}. ` +
      'The Flutter web server may not serve deep links.',
    );
  }
  await enableSemantics(page);
  console.log(`BROWSER_NAV requested=${path} current=${new URL(page.url()).pathname}`);
}

async function expectPath(page, path, label) {
  try {
    await page.waitForURL((url) => url.pathname === path, {
      timeout: 20_000,
      // Flutter uses client-side go_router history updates; waiting for a
      // complete document 'load' is unnecessary and can mask valid redirects.
      waitUntil: 'commit',
    });
  } catch (error) {
    const current = page.url();
    const pageTitle = await page.title().catch(() => '[unavailable]');
    const body = await page.locator('body').innerText({ timeout: 2000 })
      .catch(() => '[unavailable]');
    throw new Error(
      `Browser route assertion failed: ${label}. ` +
      `Expected path=${path}, actual=${current}, title=${pageTitle}, ` +
      `visibleText=${body.slice(0, 350)}. Original: ${error}`,
    );
  }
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
  // Flutter renders a virtual UI. Material InputDecoration.labelText is not
  // necessarily a native HTML <label>, so getByLabel alone can fail.
  // Wait for the actual login screen (not merely the /login URL).
  try {
    await page.getByRole('textbox', { name: /Sähköposti/i }).first().waitFor({
      state: 'visible', timeout: 15_000,
    });
  } catch {
    // Diagnostic-only fallback: no credentials have been entered yet.
    const snapshot = await page.locator('body').ariaSnapshot().catch(() => '[no ARIA snapshot]');
    const semantics = await page.locator('flt-semantics').evaluateAll(
      (nodes) => nodes.slice(0, 15).map((node) => ({
        role: node.getAttribute('role'),
        label: node.getAttribute('aria-label'),
      })),
    ).catch(() => []);
    const inputs = await page.locator('input').evaluateAll(
      (nodes) => nodes.map((node) => ({
        type: node.getAttribute('type'),
        placeholder: node.getAttribute('placeholder'),
        ariaLabel: node.getAttribute('aria-label'),
      })),
    ).catch(() => []);
    console.error('LOGIN_ACCESSIBILITY_DIAGNOSTICS', JSON.stringify({
      url: page.url(),
      snapshot: snapshot.slice(0, 2500),
      semantics,
      inputs,
    }));
    throw new Error(
      'Login email textbox is unavailable in Flutter Web semantics. ' +
      'See LOGIN_ACCESSIBILITY_DIAGNOSTICS; do not bypass authentication.',
    );
  }
  const emailInput = page.getByRole('textbox', { name: /Sähköposti/i }).first();
  // Flutter Web text editing goes through a focused browser text-input
  // bridge. Keyboard events are more faithful than relying on a synthetic
  // one-shot fill() event, which sometimes leaves the second session's
  // TextEditingController empty at the moment of submit.
  await emailInput.click();
  await emailInput.press('ControlOrMeta+A');
  await emailInput.pressSequentially(email, { delay: 20 });

  const passwordInput = page.getByRole('textbox', { name: /Salasana/i }).first();
  await passwordInput.waitFor({ state: 'visible', timeout: 15_000 });
  await passwordInput.click();
  await passwordInput.press('ControlOrMeta+A');
  await passwordInput.pressSequentially(password, { delay: 30 });
  // Make Flutter finalize the editing state before the next button action.
  await passwordInput.press('Tab');

  // Do not log password values, browser storage, tokens, or form snapshots
  // after credentials have been entered. Only check for empty-field errors.
  const passwordMissing = page.getByText('Anna salasana.', { exact: true });
  const emailMissing = page.getByText('Anna sähköpostiosoite.', { exact: true });
  if (await passwordMissing.isVisible() || await emailMissing.isVisible()) {
    throw new Error(
      'Login fields were rejected as empty before submit; ' +
      'Flutter text editing did not receive browser key events.',
    );
  }

  await page.getByRole('button', { name: 'Kirjaudu sisään', exact: true }).click();
  try {
    await expectPath(page, '/calendar', `${email} authenticated`);
  } catch (error) {
    const emptyPassword = await passwordMissing.isVisible();
    const emptyEmail = await emailMissing.isVisible();
    console.error('LOGIN_SUBMIT_DIAGNOSTICS', JSON.stringify({
      path: new URL(page.url()).pathname,
      emptyPassword,
      emptyEmail,
      // Never include field contents or authentication error text.
    }));
    throw error;
  }
}

async function main() {
  requireLocalEmulators();
  await assertPortAvailable();
  await seedVisiblePrivateEvent();
  console.log('BROWSER_PROBE seeded private event for the current calendar day');
  // On Windows spawn a fixed, literal cmd invocation instead of shell:true
  // with an argument array (Node DEP0190). No arguments come from users.
  const windows = process.platform === 'win32';
  const flutter = windows
    ? spawn('cmd.exe', ['/d', '/s', '/c', `flutter.bat ${appArgs.join(' ')}`], {
        stdio: ['ignore', 'pipe', 'pipe'],
        windowsHide: true,
      })
    : spawn('flutter', appArgs, {
        stdio: ['ignore', 'pipe', 'pipe'],
      });
  const startup = { ready: false, startupError: null };
  function processFlutterOutput(data, stream) {
    const message = data.toString();
    stream.write(`[flutter] ${message}`);
    if (message.includes('is being served at http://127.0.0.1:7357')) {
      startup.ready = true;
    }
    if (message.includes('Failed to bind web development server')) {
      startup.startupError = 'web port bind failed';
    }
  }
  flutter.stdout.on('data', (data) => processFlutterOutput(data, process.stdout));
  flutter.stderr.on('data', (data) => processFlutterOutput(data, process.stderr));
  let browser;
  try {
    await waitForWebServer(flutter, startup);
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

    for (const [label, page] of [['A', a], ['B', b], ['outsider', outsider]]) {
      page.on('pageerror', (error) => {
        console.error(`BROWSER_PAGE_ERROR ${label}: ${error.message}`);
      });
    }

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
    await textVisible(
      outsider,
      'Käyttöoikeus kalenteriin on päättynyt.',
      'unapproved account is blocked by server authorization gate',
    );

    await open(a, '/settings');
    await a.getByRole('button', { name: 'Kirjaudu ulos' }).click();
    await a.getByRole('button', { name: 'Kirjaudu ulos' }).last().click();
    await expectPath(a, '/login', 'A logout revokes private UI access');
    await open(a, '/calendar');
    await expectPath(a, '/login', 'A cannot open protected calendar');
    await a.reload({ waitUntil: 'domcontentloaded' });
    await expectPath(a, '/login', 'A cannot reload protected calendar');
    await a.goBack();
    await expectPath(a, '/login', 'A back navigation cannot restore calendar');

    await open(b, '/settings');
    await textVisible(b, 'taival-b@example.test', 'B remains signed in after A logout');
    await open(b, '/calendar');
    await expectPath(b, '/calendar', 'B calendar remains accessible');
    await b.getByText(probeTitle, { exact: true })
      .filter({ visible: true }).first().waitFor({
        state: 'visible', timeout: 20_000,
      });
    console.log('PASS B sees the private emulator-only event before revocation');
    console.log('PASS private calendar probe loaded before offline/revocation tests');

    // Test offline while the calendar is already visible. The same
    // rendered data may still be present without network: this is an
    // observation, not a claim that data was downloaded again offline.
    await contextB.setOffline(true);
    await b.waitForTimeout(1200);
    const offlineVisible = await probeVisible(b);
    console.log(`OFFLINE_OBSERVATION event still visible before next check=${offlineVisible}`);
    await b.getByText(
      'Yhteys katkesi. Kalenterin käyttöoikeutta ei voida tarkistaa.',
      { exact: true },
    ).waitFor({ state: 'visible', timeout: 35_000 });
    console.log('PASS offline access revalidation masks private event without navigation');
    if (await probeVisible(b)) {
      throw new Error('Private event remains visible after failed offline access check.');
    }
    console.log('PASS remote events hidden after failed offline access verification');
    await contextB.setOffline(false);
    await b.getByRole('button', { name: 'Tarkista uudelleen' }).click();
    await b.getByText(probeTitle, { exact: true })
      .filter({ visible: true }).first().waitFor({
        state: 'visible', timeout: 20_000,
      });
    console.log('PASS online revalidation restores authorized calendar events');

    // B remains authenticated in Chrome, but loses server-side approval.
    // Re-opening the route is a *new read*, not a claim that existing
    // rendered pixels or SDK caches are automatically erased.
    await revokeSecondUserApproval();
    console.log('BROWSER_APPROVAL revoked B in emulator while its Auth session is active');
    await b.waitForTimeout(1600);
    const staleVisible = await probeVisible(b);
    console.log(`REVOCATION_OPEN_SCREEN_OBSERVATION event still visible before next check=${staleVisible}`);
    await b.getByText('Käyttöoikeus kalenteriin on päättynyt.', {
      exact: true,
    }).waitFor({ state: 'visible', timeout: 35_000 });
    console.log('PASS open calendar detects permission revocation without navigation');
    if (await probeVisible(b)) {
      throw new Error('Private event visible after scheduled access revocation check.');
    }
    console.log('PASS open calendar clears private event after revocation revalidation');
    await open(b, '/settings');
    await textVisible(b, 'taival-b@example.test',
      'B Firebase session remains signed in after approval revocation');
    await open(b, '/calendar');
    await textVisible(
      b,
      'Käyttöoikeus kalenteriin on päättynyt.',
      'revoked B cannot load shared calendar events after fresh navigation',
    );
    console.log('PASS browser approval revocation on fresh Firestore read');
    if (await probeVisible(b)) {
      throw new Error('Revoked B still renders private probe after denied fresh read.');
    }
    console.log('PASS revoked B fresh read does not render private probe');

    // Logout removes protected UI; browser profile persists, so this also
    // checks same-profile account switching (not IndexedDB remote wipe).
    await open(b, '/settings');
    await b.getByRole('button', { name: 'Kirjaudu ulos' }).click();
    await b.getByRole('button', { name: 'Kirjaudu ulos' }).last().click();
    await expectPath(b, '/login', 'revoked B signs out');
    await b.reload({ waitUntil: 'domcontentloaded' });
    await enableSemantics(b);
    await expectPath(b, '/login', 'B logout survives browser reload');
    if (await probeVisible(b)) {
      throw new Error('Private probe visible on login page after B logout.');
    }
    console.log('PASS private calendar probe is not visible after logout/reload');

    // Keep exactly the same BrowserContext (cookies, IndexedDB and localStorage),
    // but reopen the Flutter page. This models closing and reopening a tab
    // after logout, and avoids sharing the old tab's Flutter text-input bridge
    // with the next login. It does NOT create a fresh incognito profile.
    await b.close();
    const switchedB = await contextB.newPage();
    switchedB.on('pageerror', (error) => {
      console.error(`BROWSER_PAGE_ERROR switched-B: ${error.message}`);
    });
    await signIn(switchedB, 'taival-outsider@example.test');
    await open(switchedB, '/settings');
    await textVisible(
      switchedB,
      'taival-outsider@example.test',
      'same-browser profile switched to outsider identity',
    );
    await open(switchedB, '/calendar');
    await textVisible(
      switchedB,
      'Käyttöoikeus kalenteriin on päättynyt.',
      'same-browser account switch cannot read protected Firestore events',
    );
    if (await probeVisible(switchedB)) {
      throw new Error('Private probe leaked to outsider after switching user in same browser.');
    }
    console.log('PASS same-browser outsider never displays private event');

    await contextA.close();
    await contextB.close();
    await outsiderContext.close();
    console.log('PASS isolated browser security smoke test');
  } finally {
    await browser?.close();
    await stopFlutterTree(flutter);
  }
}

await main();
