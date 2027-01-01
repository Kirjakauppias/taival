import { readFileSync } from 'node:fs';
import { initializeTestEnvironment } from '@firebase/rules-unit-testing';
import { initializeApp, deleteApp } from 'firebase/app';
import {
  getAuth,
  connectAuthEmulator,
  signInWithEmailAndPassword,
  signOut,
} from 'firebase/auth';
import {
  getFirestore,
  connectFirestoreEmulator,
  doc,
  setDoc,
  getDoc,
  getDocFromServer,
  getDocFromCache,
  terminate,
} from 'firebase/firestore';

const projectId = 'demo-taival-integration';
const password = 'LocalTestOnly_2027!';
const host = '127.0.0.1';
const approvalPath = ['_internal', 'approvedUsers'];
const eventPath = ['calendars', 'shared', 'events', 'revocation-probe'];

function requireIsolatedEmulators() {
  if (process.env.FIRESTORE_EMULATOR_HOST !== '127.0.0.1:8080' ||
      process.env.FIREBASE_AUTH_EMULATOR_HOST !== '127.0.0.1:9099' ||
      (process.env.GCLOUD_PROJECT && process.env.GCLOUD_PROJECT !== projectId) ||
      (process.env.GCLOUD_PROJECT_ID && process.env.GCLOUD_PROJECT_ID !== projectId)) {
    throw new Error('Refusing to run outside the isolated demo Auth/Firestore emulators.');
  }
}
function check(condition, message) {
  if (!condition) throw new Error(message);
}
async function expectDenied(operation, context) {
  try {
    await operation();
  } catch (error) {
    check(error.code === 'permission-denied',
      `${context}: expected permission-denied, got ${error.code ?? error.name}`);
    console.log(`PASS ${context}: permission-denied`);
    return;
  }
  throw new Error(`${context}: request succeeded unexpectedly`);
}
async function userSession(name, email) {
  const app = initializeApp({
    apiKey: 'emulator-only-api-key',
    projectId,
    appId: `1:123456789:web:${name.padEnd(12, '0')}`,
  }, `revocation-${name}`);
  const auth = getAuth(app);
  connectAuthEmulator(auth, 'http://127.0.0.1:9099', { disableWarnings: true });
  const firestore = getFirestore(app);
  connectFirestoreEmulator(firestore, host, 8080);
  const credentials = await signInWithEmailAndPassword(auth, email, password);
  return { app, auth, firestore, uid: credentials.user.uid };
}

requireIsolatedEmulators();
const env = await initializeTestEnvironment({
  projectId,
  firestore: {
    rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8'),
  },
});
const sessions = [];
try {
  const a = await userSession('a', 'taival-a@example.test');
  const b = await userSession('b', 'taival-b@example.test');
  sessions.push(a, b);
  check(a.uid !== b.uid, 'A and B must be distinct authenticated UIDs.');

  const approvalRef = doc(a.firestore, ...approvalPath);
  const eventA = doc(a.firestore, ...eventPath);
  const eventB = doc(b.firestore, ...eventPath);

  // The trusted emulator fixture is the only actor able to write approvals.
  // Never send the admin context into the browser or expose test tokens.
  await env.withSecurityRulesDisabled(async (admin) => {
    await setDoc(doc(admin.firestore(), ...eventPath), {
      title: 'Private revocation probe – emulator only',
      isAllDay: true,
      startDate: '2027-01-15', endDate: '2027-01-16',
    });
  });
  const initialA = await getDocFromServer(eventA);
  const initialB = await getDocFromServer(eventB);
  check(initialA.exists() && initialB.exists(), 'Both users must read seeded event before revocation.');
  console.log('PASS both independent Auth sessions can read the probe from server');

  // Revocation preserves A but replaces B with a distinct synthetic UID.
  // This is a real server Rules read with existing, still-signed-in B.
  await env.withSecurityRulesDisabled(async (admin) => {
    await setDoc(doc(admin.firestore(), ...approvalPath), {
      userAUid: a.uid,
      userBUid: 'replacement-uid-emulator-only',
    });
  });
  await expectDenied(() => getDocFromServer(eventB),
    'revoked B cannot fetch event from server in already-open session');
  await expectDenied(() => getDoc(approvalRef),
    'even approved A cannot read private approval document');
  check((await getDocFromServer(eventA)).exists(),
    'A must retain authorized server reads after B revocation.');
  console.log('PASS approved A remains authorized after B revocation');

  // IMPORTANT: Security Rules do not erase data already received.
  // The SDK may return a previously cached document even after its
  // server access is revoked. This is diagnostic, NOT a test success
  // condition and must not be used to authorize UI rendering.
  try {
    const cached = await getDocFromCache(eventB);
    console.log(`CACHE_OBSERVATION revoked B in-memory cache has document=${cached.exists()}`);
  } catch (error) {
    console.log(`CACHE_OBSERVATION revoked B cache unavailable; code=${error.code ?? error.name}`);
  }

  // Restore fixture, not a production permission change.
  await env.withSecurityRulesDisabled(async (admin) => {
    await setDoc(doc(admin.firestore(), ...approvalPath), {
      userAUid: a.uid, userBUid: b.uid,
    });
  });
  check((await getDocFromServer(eventB)).exists(),
    'Reapproved B must be allowed a new server read.');
  console.log('PASS B server read restored after explicit approval restoration');
  console.log('PASS emulator revocation/security test');
} finally {
  for (const session of sessions.reverse()) {
    await signOut(session.auth).catch(() => {});
    await terminate(session.firestore).catch(() => {});
    await deleteApp(session.app).catch(() => {});
  }
  await env.cleanup();
}
