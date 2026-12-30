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
  query,
  where,
  setDoc,
  serverTimestamp,
  Timestamp,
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
const eventRef = (db, id) => doc(db, 'calendars', 'shared', 'events', id);
const eventsRef = (db) => collection(db, 'calendars', 'shared', 'events');

function validTimedEvent(uid, overrides = {}) {
  return {
    title: 'Test event', description: null,
    start: Timestamp.fromDate(new Date('2027-01-15T10:00:00Z')),
    end: Timestamp.fromDate(new Date('2027-01-15T11:00:00Z')),
    startDate: null, endDate: null,
    category: 'shared', isAllDay: false,
    createdBy: uid, updatedBy: uid,
    createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
    schemaVersion: 1, revision: 1,
    ...overrides,
  };
}

function validAllDayEvent(uid, overrides = {}) {
  return validTimedEvent(uid, {
    start: null, end: null,
    startDate: '2027-01-15', endDate: '2027-01-16',
    isAllDay: true,
    ...overrides,
  });
}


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
      rules: readFileSync(new URL('../../firestore.rules', import.meta.url), 'utf8'),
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

test('both approved users may get and list events', async () => {
  for (const uid of [USER_A, USER_B]) {
    const db = asUser(uid);
    await assertSucceeds(getDoc(eventRef(db, 'demo')));
    await assertSucceeds(getDocs(eventsRef(db)));
  }
});

test('both approved users can create, cross-edit and delete a timed event', async () => {
  const dbA = asUser(USER_A);
  const dbB = asUser(USER_B);
  await assertSucceeds(setDoc(eventRef(dbA, 'new-timed'), validTimedEvent(USER_A)));
  await assertSucceeds(getDoc(eventRef(dbB, 'new-timed')));
  await assertSucceeds(updateDoc(eventRef(dbB, 'new-timed'), {
    title: 'Updated by B', updatedBy: USER_B,
    updatedAt: serverTimestamp(), revision: 2,
  }));
  await assertSucceeds(deleteDoc(eventRef(dbA, 'new-timed')));
});

test('approved users can create all-day events in any category', async () => {
  const values = ['workShift', 'personalA', 'personalB', 'shared'];
  for (let i = 0; i < values.length; i++) {
    const uid = i % 2 ? USER_B : USER_A;
    await assertSucceeds(setDoc(eventRef(asUser(uid), 'all-day-' + i),
      validAllDayEvent(uid, { category: values[i] })));
  }
});

test('anonymous and outsider cannot get, list, create, update or delete events', async () => {
  for (const db of [anonymous(), asUser(OUTSIDER)]) {
    await assertFails(getDoc(eventRef(db, 'demo')));
    await assertFails(getDocs(eventsRef(db)));
    await assertFails(setDoc(eventRef(db, 'denied'), validTimedEvent(OUTSIDER)));
    await assertFails(updateDoc(eventRef(db, 'demo'), { title: 'Forbidden' }));
    await assertFails(deleteDoc(eventRef(db, 'demo')));
  }
});

test('event creation rejects invalid field shape, data and spoofed authorship', async () => {
  const db = asUser(USER_A);
  const invalid = [
    { title: '' },
    { title: '   ' },
    { title: 'x'.repeat(201) },
    { description: 'x'.repeat(2001) },
    { category: 'other' },
    { category: 7 },
    { start: Timestamp.fromDate(new Date('2027-01-15T12:00:00Z')) },
    { startDate: '2027-01-15' },
    { isAllDay: true },
    { createdBy: USER_B },
    { updatedBy: USER_B },
    { revision: 0 },
    { revision: 2 },
    { schemaVersion: 2 },
    { extra: 'unexpected' },
    { createdAt: Timestamp.fromDate(new Date('2020-01-01T00:00:00Z')) },
  ];
  for (const [i, overrides] of invalid.entries()) {
    await assertFails(setDoc(eventRef(db, 'invalid-create-' + i), validTimedEvent(USER_A, overrides)));
  }
  const missing = validTimedEvent(USER_A);
  delete missing.description;
  await assertFails(setDoc(eventRef(db, 'missing-field'), missing));
});

test('all-day events reject malformed or reversed date ranges', async () => {
  const db = asUser(USER_A);
  const invalid = [
    { startDate: '2027-1-15' },
    { startDate: '2027-13-15' },
    { startDate: '2027-01-32' },
    { endDate: '2027-01-15' },
    { startDate: '2027-01-17' },
    { start: Timestamp.fromDate(new Date('2027-01-15T00:00:00Z')) },
  ];
  for (const [i, overrides] of invalid.entries()) {
    await assertFails(setDoc(eventRef(db, 'invalid-day-' + i), validAllDayEvent(USER_A, overrides)));
  }
});

test('updates reject overwritten creator, timestamps and skipped revisions', async () => {
  const dbA = asUser(USER_A), dbB = asUser(USER_B);
  await assertSucceeds(setDoc(eventRef(dbA, 'protected'), validTimedEvent(USER_A)));
  const invalid = [
    { createdBy: USER_B },
    { createdAt: serverTimestamp() },
    { updatedBy: USER_A },
    { revision: 1 },
    { revision: 3 },
    { schemaVersion: 2 },
    { extra: true },
    { title: '' },
  ];
  for (const [i, mutation] of invalid.entries()) {
    await assertFails(updateDoc(eventRef(dbB, 'protected'), {
      title: 'Attempt ' + i,
      updatedBy: USER_B, updatedAt: serverTimestamp(), revision: 2,
      ...mutation,
    }));
  }
});

test('revoking approval immediately denies event access and writes', async () => {
  await assertSucceeds(setDoc(eventRef(asUser(USER_B), 'before-revoke'), validTimedEvent(USER_B)));
  await env.withSecurityRulesDisabled(async (admin) => {
    await setDoc(approvalRef(admin.firestore()), { userAUid: USER_A, userBUid: REPLACEMENT });
  });
  const revoked = asUser(USER_B);
  await assertFails(getDoc(eventRef(revoked, 'before-revoke')));
  await assertFails(getDocs(eventsRef(revoked)));
  await assertFails(setDoc(eventRef(revoked, 'after-revoke'), validTimedEvent(USER_B)));
  await assertFails(deleteDoc(eventRef(revoked, 'before-revoke')));
  await assertSucceeds(getDoc(eventRef(asUser(REPLACEMENT), 'before-revoke')));
});

test('invalid or missing approval denies event CRUD', async () => {
  for (const approval of [
    null, { userAUid: USER_A }, { userAUid: USER_A, userBUid: USER_A },
  ]) {
    await env.clearFirestore();
    await provisionAsAdministrator(approval);
    const db = asUser(USER_A);
    await assertFails(getDoc(eventRef(db, 'demo')));
    await assertFails(getDocs(eventsRef(db)));
    await assertFails(setDoc(eventRef(db, 'no-approval'), validTimedEvent(USER_A)));
    await assertFails(deleteDoc(eventRef(db, 'demo')));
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

test('approved clients cannot access nested event subcollections', async () => {
  for (const uid of [USER_A, USER_B]) {
    const db = asUser(uid);
    const nested = doc(db, 'calendars', 'shared', 'events', 'demo', 'privateNotes', 'note-1');
    const nestedCollection = collection(db, 'calendars', 'shared', 'events', 'demo', 'privateNotes');
    await assertFails(getDoc(nested));
    await assertFails(getDocs(nestedCollection));
    await assertFails(setDoc(nested, { text: 'Not authorized' }));
    await assertFails(updateDoc(nested, { text: 'Not authorized' }));
    await assertFails(deleteDoc(nested));
  }
});

test('updates require request-time timestamps and the actual editor UID', async () => {
  const author = asUser(USER_A);
  const editor = asUser(USER_B);
  await assertSucceeds(setDoc(eventRef(author, 'timestamp-protected'), validTimedEvent(USER_A)));

  const wrongTimestamp = Timestamp.fromDate(new Date('2027-01-15T12:00:00Z'));
  await assertFails(updateDoc(eventRef(editor, 'timestamp-protected'), {
    title: 'Forged time', updatedBy: USER_B,
    updatedAt: wrongTimestamp, revision: 2,
  }));
  await assertFails(updateDoc(eventRef(editor, 'timestamp-protected'), {
    title: 'Forged editor', updatedBy: USER_A,
    updatedAt: serverTimestamp(), revision: 2,
  }));
  await assertFails(updateDoc(eventRef(editor, 'timestamp-protected'), {
    title: 'Removed description', description: null,
    updatedBy: USER_B, updatedAt: wrongTimestamp, revision: 2,
  }));
});

test('consecutive valid revisions work and stale update is rejected', async () => {
  const dbA = asUser(USER_A);
  const dbB = asUser(USER_B);
  const id = 'consecutive-revisions';
  await assertSucceeds(setDoc(eventRef(dbA, id), validTimedEvent(USER_A)));
  await assertSucceeds(updateDoc(eventRef(dbB, id), {
    title: 'Revision 2', updatedBy: USER_B,
    updatedAt: serverTimestamp(), revision: 2,
  }));
  await assertSucceeds(updateDoc(eventRef(dbA, id), {
    title: 'Revision 3', updatedBy: USER_A,
    updatedAt: serverTimestamp(), revision: 3,
  }));
  await assertFails(updateDoc(eventRef(dbB, id), {
    title: 'Stale revision 2', updatedBy: USER_B,
    updatedAt: serverTimestamp(), revision: 2,
  }));
  const snapshot = await assertSucceeds(getDoc(eventRef(dbA, id)));
  if (snapshot.data().revision !== 3 || snapshot.data().title !== 'Revision 3') {
    throw new Error('Expected the newest revision to remain unchanged');
  }
});

test('both users may query timed and all-day event ranges', async () => {
  const dbA = asUser(USER_A);
  const dbB = asUser(USER_B);
  await assertSucceeds(setDoc(eventRef(dbA, 'range-timed'), validTimedEvent(USER_A)));
  await assertSucceeds(setDoc(eventRef(dbB, 'range-day'), validAllDayEvent(USER_B)));

  const timed = query(eventsRef(dbA),
    where('isAllDay', '==', false),
    where('start', '<', Timestamp.fromDate(new Date('2027-01-16T00:00:00Z'))),
    where('end', '>', Timestamp.fromDate(new Date('2027-01-15T00:00:00Z'))));
  const allDay = query(eventsRef(dbB),
    where('isAllDay', '==', true),
    where('startDate', '<', '2027-01-16'),
    where('endDate', '>', '2027-01-15'));

  const timedSnapshot = await assertSucceeds(getDocs(timed));
  const allDaySnapshot = await assertSucceeds(getDocs(allDay));
  if (!timedSnapshot.docs.some((d) => d.id === 'range-timed')) {
    throw new Error('Timed overlap query missed an overlapping event');
  }
  if (!allDaySnapshot.docs.some((d) => d.id === 'range-day')) {
    throw new Error('Date-only overlap query missed an overlapping event');
  }
});

// Known design limitations; intentionally not asserted as security guarantees.
// A YYYY-MM-DD regex alone cannot reject 2027-02-30. The future repository
// must validate Gregorian dates; this still needs an emulator-backed solution.
test.todo('reject impossible Gregorian calendar dates such as 2027-02-30');
// An authenticated approved client can currently delete without providing an
// expected revision. The future transaction-aware repository must prevent
// deleting an event based on stale UI state.
test.todo('protect deletion against stale expected revisions');
