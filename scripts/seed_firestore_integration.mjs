import { readFileSync } from 'node:fs';
import { initializeTestEnvironment } from '@firebase/rules-unit-testing';
import { doc, setDoc } from 'firebase/firestore';

const projectId = 'demo-taival-integration';
const authBase = 'http://127.0.0.1:9099';
const users = [
  { email: 'taival-a@example.test', password: 'LocalTestOnly_2027!' },
  { email: 'taival-b@example.test', password: 'LocalTestOnly_2027!' },
  { email: 'taival-outsider@example.test', password: 'LocalTestOnly_2027!' },
];

async function createEmulatorUser(user) {
  const response = await fetch(
    authBase + '/identitytoolkit.googleapis.com/v1/accounts:signUp?key=emulator-only',
    {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ ...user, returnSecureToken: true }),
    },
  );
  const data = await response.json();
  if (!response.ok || !data.localId) {
    throw new Error('Authentication emulator fixture failed: ' +
      JSON.stringify(data));
  }
  return data.localId;
}

if (!process.env.FIRESTORE_EMULATOR_HOST?.startsWith('127.0.0.1:') &&
    !process.env.FIRESTORE_EMULATOR_HOST?.startsWith('localhost:')) {
  throw new Error('Refusing to seed: FIRESTORE_EMULATOR_HOST is not local.');
}
if (!process.env.FIREBASE_AUTH_EMULATOR_HOST?.startsWith('127.0.0.1:') &&
    !process.env.FIREBASE_AUTH_EMULATOR_HOST?.startsWith('localhost:')) {
  throw new Error('Refusing to seed: FIREBASE_AUTH_EMULATOR_HOST is not local.');
}
if (process.env.GCLOUD_PROJECT && process.env.GCLOUD_PROJECT !== projectId) {
  throw new Error('Refusing to seed an unexpected project.');
}

const [uidA, uidB, uidOutsider] = await Promise.all(
  users.map(createEmulatorUser),
);
if (new Set([uidA, uidB, uidOutsider]).size !== 3) {
  throw new Error('Emulator test UIDs must be different.');
}

const env = await initializeTestEnvironment({
  projectId,
  firestore: {
    rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8'),
  },
});
try {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (admin) => {
    const db = admin.firestore();
    await setDoc(doc(db, '_internal', 'approvedUsers'), {
      userAUid: uidA,
      userBUid: uidB,
    });
    await setDoc(doc(db, 'calendars', 'shared'), {
      name: 'Taival emulator-only test calendar',
    });
  });
  console.log('Emulator-only users and two-UID approval configured.');
  console.log('No real account or production Firestore project was used.');
} finally {
  await env.cleanup();
}
