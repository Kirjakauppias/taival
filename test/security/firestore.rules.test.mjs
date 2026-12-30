import { readFileSync } from 'node:fs';
import { after, before, beforeEach, test } from 'node:test';

import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  collection,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  setDoc,
  updateDoc,
} from 'firebase/firestore';

// These are invented emulator-only identities. Do not copy real Firebase UIDs
// or credentials into tests, documentation or the public repository.
const USER_A = 'emulator-user-a';
const USER_B = 'emulator-user-b';
const OUTSIDER = 'emulator-unapproved-user';
const REPLACEMENT = 'emulator-replacement-user';

const defaultApproval = {
  userAUid: USER_A,
  userBUid: USER_B,
};

let env;

const calendarRef = (db) => doc(db, 'calendars', 'shared');
const approvalRef = (db) => doc(db, '_internal', 'approvedUsers');

function asUser(uid) {
  return env.authenticatedContext(uid).firestore();
}

function anonymous() {
  return env.unauthenticatedContext().firestore();
}

async function provisionAsAdministrator(approval = defaultApproval) {
  // Security Rules disabled ONLY inside this emulator fixture/setup callback.
  // This simulates the Firebase Console / trusted Admin SDK, not a client API.
  await env.withSecurityRulesDisabled(async (admin) => {
    const db = admin.firestore();

    if (approval !== null) {
      await setDoc(approvalRef(db), approval);
    }

    await setDoc(calendarRef(db), { name: 'Taival test calendar' });
    await setDoc(doc(db, 'calendars', 'shared', 'events', 'demo'), {
      title: 'Private test event',
    });
  });
}

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-taival-rules',
    firestore: {
      rules: readFileSync(new URL('../../../firestore.rules', import.meta.url), 'utf8'),
    },
  });
});

after(async () => {
  await env?.cleanup();
});

beforeEach(async () => {
  await env.clearFirestore();
  await provisionAsAdministrator();
});

test('both distinct approved UIDs may GET the shared calendar metadata', async () => {
  await assertSucceeds(getDoc(calendarRef(asUser(USER_A))));
  await assertSucceeds(getDoc(calendarRef(asUser(USER_B))));
});

test('anonymous clients cannot read the shared calendar', async () => {
  await assertFails(getDoc(calendarRef(anonymous())));
});

test('another authenticated Firebase UID cannot read the shared calendar', async () => {
  await assertFails(getDoc(calendarRef(asUser(OUTSIDER))));
});

test('even approved users cannot GET or LIST the private approval document', async () => {
  for (const uid of [USER_A, USER_B, OUTSIDER]) {
    const db = asUser(uid);
    await assertFails(getDoc(approvalRef(db)));
    await assertFails(getDocs(collection(db, '_internal')));
  }

  await assertFails(getDoc(approvalRef(anonymous())));
});

test('no client, even an approved one, can create/update/delete approval data', async () => {
  for (const uid of [USER_A, USER_B, OUTSIDER]) {
    const db = asUser(uid);
    await assertFails(setDoc(approvalRef(db), {
      userAUid: uid,
      userBUid: OUTSIDER,
    }));
    await assertFails(updateDoc(approvalRef(db), { userAUid: uid }));
    await assertFails(deleteDoc(approvalRef(db)));
  }
});

test('approved users cannot LIST calendars or GET unrelated calendars', async () => {
  for (const uid of [USER_A, USER_B]) {
    const db = asUser(uid);
    await assertFails(getDocs(collection(db, 'calendars')));
    await assertFails(getDoc(doc(db, 'calendars', 'another')));
  }
});

test('approved users cannot CREATE/UPDATE/DELETE shared calendar metadata', async () => {
  for (const uid of [USER_A, USER_B]) {
    const db = asUser(uid);
    await assertFails(setDoc(calendarRef(db), { name: 'Malicious update' }));
    await assertFails(updateDoc(calendarRef(db), { name: 'Malicious update' }));
    await assertFails(deleteDoc(calendarRef(db)));
  }
});

test('nested event data is inaccessible even to approved users', async () => {
  for (const uid of [USER_A, USER_B]) {
    const db = asUser(uid);
    const event = doc(db, 'calendars', 'shared', 'events', 'demo');
    await assertFails(getDoc(event));
    await assertFails(getDocs(collection(db, 'calendars', 'shared', 'events')));
    await assertFails(setDoc(event, { title: 'Attempt to change event' }));
    await assertFails(updateDoc(event, { title: 'Attempt to change event' }));
    await assertFails(deleteDoc(event));
  }
});

test('all other document paths and all anonymous writes are denied', async () => {
  for (const db of [asUser(USER_A), asUser(OUTSIDER), anonymous()]) {
    const other = doc(db, 'users', 'any-profile');
    await assertFails(getDoc(other));
    await assertFails(setDoc(other, { access: true }));
    await assertFails(setDoc(calendarRef(db), { name: 'Not allowed' }));
  }
});

test('no approval document means fail closed, even for known UIDs', async () => {
  await env.clearFirestore();
  await provisionAsAdministrator(null);

  await assertFails(getDoc(calendarRef(asUser(USER_A))));
  await assertFails(getDoc(calendarRef(asUser(USER_B))));
});

for (const [label, invalidApproval] of [
  ['only one UID', { userAUid: USER_A }],
  ['duplicate UIDs', { userAUid: USER_A, userBUid: USER_A }],
  ['numeric UID', { userAUid: USER_A, userBUid: 42 }],
  ['empty UID', { userAUid: USER_A, userBUid: '' }],
]) {
  test(`invalid approval (${label}) denies all access`, async () => {
    await env.clearFirestore();
    await provisionAsAdministrator(invalidApproval);

    await assertFails(getDoc(calendarRef(asUser(USER_A))));
    await assertFails(getDoc(calendarRef(asUser(USER_B))));
  });
}

test('replacing one administrator-approved UID revokes the old one', async () => {
  await assertSucceeds(getDoc(calendarRef(asUser(USER_A))));
  await assertSucceeds(getDoc(calendarRef(asUser(USER_B))));

  await env.withSecurityRulesDisabled(async (admin) => {
    await setDoc(approvalRef(admin.firestore()), {
      userAUid: USER_A,
      userBUid: REPLACEMENT,
    });
  });

  await assertSucceeds(getDoc(calendarRef(asUser(USER_A))));
  await assertSucceeds(getDoc(calendarRef(asUser(REPLACEMENT))));
  await assertFails(getDoc(calendarRef(asUser(USER_B))));
});
