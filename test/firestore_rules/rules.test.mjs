// 6.4 firestore.rules (spec 034 FR-007, SC-003), run in the Firebase emulator: `npm test` here.
import { readFileSync } from 'node:fs';
import { after, before, beforeEach, describe, test } from 'node:test';

import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  Bytes,
  Timestamp,
  collection,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  limit,
  orderBy,
  query,
  serverTimestamp,
  setDoc,
  updateDoc,
  where,
  writeBatch,
} from 'firebase/firestore';

let env;

const MINUTE = 60 * 1000;
const HOUR = 60 * MINUTE;
const at = (ms) => Timestamp.fromMillis(Date.now() + ms);
const db = (uid) => env.authenticatedContext(uid).firestore();
const guest = () => env.unauthenticatedContext().firestore();
const image = (size) => Bytes.fromUint8Array(new Uint8Array(size));
const pair = (a, b) => (a < b ? `${a}_${b}` : `${b}_${a}`);
const codes = { an: 'AAAA2222', binh: 'BBBB2222', chi: 'CCCC2222', dung: 'DDDD2222' };

const profile = (uid, extra = {}) => ({
  shareName: uid.toUpperCase(),
  username: `${uid}.hoc`,
  inviteCode: codes[uid],
  mascot: 'gret',
  style: '',
  worn: {},
  updatedAt: serverTimestamp(),
  ...extra,
});

const photo = (owner, to, extra = {}) => ({
  owner,
  to,
  kind: 'session',
  minutes: 45,
  category: 'personal',
  caption: '',
  createdAt: serverTimestamp(),
  expiresAt: at(24 * HOUR),
  ...extra,
});

/** Seeds records as the server, without rules. */
const seed = (write) => env.withSecurityRulesDisabled((context) => write(context.firestore()));

const join = (store, uid) => {
  const batch = writeBatch(store);
  batch.set(doc(store, 'friendPrivate', uid), { over13: true, consentAt: serverTimestamp() });
  batch.set(doc(store, 'usernames', `${uid}.hoc`), { uid });
  batch.set(doc(store, 'inviteCodes', codes[uid]), { uid });
  batch.set(doc(store, 'shareProfiles', uid), profile(uid));
  return batch.commit();
};

const seedFriendship = (a, b, status = 'accepted', from = a) =>
  seed((store) =>
    setDoc(doc(store, 'friendships', pair(a, b)), {
      members: [a, b].sort(),
      from,
      status,
      createdAt: at(-HOUR),
    }),
  );

const seedPhoto = (id, owner, to, extra = {}) =>
  seed(async (store) => {
    await setDoc(doc(store, 'photos', id), photo(owner, to, { createdAt: at(-HOUR), ...extra }));
    await setDoc(doc(store, 'photos', id, 'blob', 'image'), { data: image(100) });
  });

const block = (a, b) => seed((store) => setDoc(doc(store, 'blocks', a, 'blocked', b), { at: at(0) }));

/** The query the app runs for one friend's photos. */
const feedQuery = (store, owner, me) =>
  query(
    collection(store, 'photos'),
    where('owner', '==', owner),
    where('to', 'array-contains', me),
    where('expiresAt', '>', at(5 * MINUTE)),
    orderBy('expiresAt', 'desc'),
    limit(21),
  );

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-disgret',
    firestore: { rules: readFileSync('firestore.rules', 'utf8') },
  });
});

after(() => env.cleanup());

// an and binh are friends; chi joined but is a stranger; dung never joined.
beforeEach(async () => {
  await env.clearFirestore();
  for (const uid of ['an', 'binh', 'chi']) await join(db(uid), uid);
  await seedFriendship('an', 'binh');
});

describe('private sync data stays private (unchanged)', () => {
  test('only the owner reads and writes users/{uid}', async () => {
    const mine = doc(db('an'), 'users', 'an', 'records', 'goals__g1');
    await assertSucceeds(setDoc(mine, { box: 'goals' }));
    await assertSucceeds(getDoc(mine));
    await assertFails(getDoc(doc(db('binh'), 'users', 'an', 'records', 'goals__g1')));
    await assertFails(setDoc(doc(db('binh'), 'users', 'an', 'records', 'x'), { box: 'goals' }));
    await assertFails(getDoc(doc(guest(), 'users', 'an', 'records', 'goals__g1')));
  });

  test('unknown collections are closed', async () => {
    await assertFails(setDoc(doc(db('an'), 'anything', 'x'), { a: 1 }));
    await assertFails(getDoc(doc(db('an'), 'anything', 'x')));
  });
});

describe('joining', () => {
  test('consent must say 13 or older and carry nothing else', async () => {
    const mine = doc(db('dung'), 'friendPrivate', 'dung');
    await assertFails(setDoc(mine, { over13: false, consentAt: serverTimestamp() }));
    await assertFails(setDoc(mine, { over13: true, consentAt: serverTimestamp(), age: 15 }));
    await assertSucceeds(join(db('dung'), 'dung'));
    await assertFails(getDoc(doc(db('an'), 'friendPrivate', 'dung')));
  });

  test('a taken username cannot be claimed', async () => {
    await assertSucceeds(
      setDoc(doc(db('dung'), 'friendPrivate', 'dung'), {
        over13: true,
        consentAt: serverTimestamp(),
      }),
    );
    await assertFails(setDoc(doc(db('dung'), 'usernames', 'an.hoc'), { uid: 'dung' }));
    await assertFails(deleteDoc(doc(db('dung'), 'usernames', 'an.hoc')));
  });

  test('a profile cannot use another account\'s username or add fields', async () => {
    const mine = doc(db('chi'), 'shareProfiles', 'chi');
    await assertFails(setDoc(mine, profile('chi', { username: 'an.hoc' })));
    await assertFails(setDoc(mine, profile('chi', { email: 'x@y.z' })));
    await assertSucceeds(setDoc(mine, profile('chi', { shareName: 'Chi mới' })));
  });

  test('names are looked up exactly, by joined users, and never listed', async () => {
    await assertSucceeds(getDoc(doc(db('chi'), 'usernames', 'an.hoc')));
    await assertSucceeds(getDoc(doc(db('chi'), 'inviteCodes', codes.an)));
    await assertFails(getDocs(collection(db('chi'), 'usernames')));
    await assertFails(getDocs(collection(db('chi'), 'inviteCodes')));
    await assertFails(getDocs(collection(db('chi'), 'shareProfiles')));
    await assertFails(getDoc(doc(db('dung'), 'usernames', 'an.hoc')));
    await assertFails(getDoc(doc(guest(), 'usernames', 'an.hoc')));
  });
});

describe('friendship', () => {
  const request = (from, to, extra = {}) =>
    setDoc(doc(db(from), 'friendships', pair(from, to)), {
      members: [from, to].sort(),
      from,
      status: 'pending',
      createdAt: serverTimestamp(),
      ...extra,
    });
  const accept = (who, a, b) =>
    updateDoc(doc(db(who), 'friendships', pair(a, b)), {
      status: 'accepted',
      acceptedAt: serverTimestamp(),
    });

  test('a request is pending, and only the receiver accepts it', async () => {
    await assertFails(request('chi', 'an', { status: 'accepted' }));
    await assertSucceeds(request('chi', 'an'));
    await assertFails(accept('chi', 'chi', 'an'));
    await assertFails(accept('binh', 'chi', 'an'));
    await assertSucceeds(accept('an', 'chi', 'an'));
  });

  test('nobody makes a request in another name or to someone who never joined', async () => {
    await assertFails(request('chi', 'an', { from: 'an' }));
    await assertFails(request('chi', 'dung'));
  });

  test('each side lists only its own friendships', async () => {
    const mine = (uid) =>
      query(collection(db(uid), 'friendships'), where('members', 'array-contains', uid));
    await assertSucceeds(getDocs(mine('an')));
    await assertFails(
      getDocs(query(collection(db('chi'), 'friendships'), where('members', 'array-contains', 'an'))),
    );
    await assertFails(getDoc(doc(db('chi'), 'friendships', pair('an', 'binh'))));
  });

  test('profiles: the two sides of a request see each other, strangers do not', async () => {
    const see = (who, whom) => getDoc(doc(db(who), 'shareProfiles', whom));
    await assertSucceeds(see('binh', 'an'));
    await assertFails(see('chi', 'an'));
    await seedFriendship('an', 'chi', 'pending', 'chi');
    await assertSucceeds(see('chi', 'an'));
    await assertSucceeds(see('an', 'chi'));
  });

  test('a block stops requests, acceptance and the profile', async () => {
    await seedFriendship('an', 'chi', 'pending', 'chi');
    await block('an', 'chi');
    await assertFails(accept('an', 'an', 'chi'));
    await assertFails(getDoc(doc(db('chi'), 'shareProfiles', 'an')));
    await assertSucceeds(deleteDoc(doc(db('an'), 'friendships', pair('an', 'chi'))));
    await assertFails(request('chi', 'an'));
    await assertFails(getDoc(doc(db('chi'), 'blocks', 'an', 'blocked', 'chi')));
  });
});

describe('photos', () => {
  const send = (owner, id, to, extra = {}, size = 1000) => {
    const store = db(owner);
    const batch = writeBatch(store);
    batch.set(doc(store, 'photos', id), photo(owner, to, extra));
    batch.set(doc(store, 'photos', id, 'blob', 'image'), { data: image(size) });
    return batch.commit();
  };
  const read = (who, id) => getDoc(doc(db(who), 'photos', id));
  const readImage = (who, id) => getDoc(doc(db(who), 'photos', id, 'blob', 'image'));

  test('a joined owner sends a photo with its image', async () => {
    await assertSucceeds(send('an', 'p1', ['binh']));
    await assertSucceeds(getDocs(feedQuery(db('binh'), 'an', 'binh')));
  });

  test('the image is at most 204800 bytes', async () => {
    await assertSucceeds(send('an', 'p1', ['binh'], {}, 204800));
    await assertFails(send('an', 'p2', ['binh'], {}, 204801));
  });

  test('field limits: caption, recipients, label, times and owner', async () => {
    await assertFails(send('an', 'p1', ['binh'], { caption: 'a'.repeat(81) }));
    await assertFails(send('an', 'p2', []));
    await assertFails(send('an', 'p3', Array.from({ length: 31 }, (_, i) => `f${i}`)));
    await assertFails(send('an', 'p4', ['binh'], { kind: 'typed' }));
    await assertFails(send('an', 'p5', ['binh'], { expiresAt: at(48 * HOUR) }));
    await assertFails(send('an', 'p6', ['binh'], { createdAt: at(-HOUR) }));
    await assertFails(send('an', 'p7', ['binh'], { owner: 'binh' }));
    await assertFails(send('an', 'p8', ['binh'], { location: '10,106' }));
    await assertFails(send('dung', 'p9', ['an']));
  });

  test('a chosen friend reads it; a stranger and an unchosen friend do not', async () => {
    await seedPhoto('p1', 'an', ['binh', 'chi']);
    await assertSucceeds(read('an', 'p1'));
    await assertSucceeds(read('binh', 'p1'));
    await assertSucceeds(readImage('binh', 'p1'));
    // chi is a recipient on paper but not a friend.
    await assertFails(read('chi', 'p1'));
    await assertFails(readImage('chi', 'p1'));
    await assertFails(getDocs(feedQuery(db('chi'), 'an', 'chi')));
    await assertFails(read('dung', 'p1'));
    await assertFails(getDoc(doc(guest(), 'photos', 'p1')));

    await seedFriendship('an', 'chi');
    await seedPhoto('p2', 'an', ['binh']);
    await assertFails(read('chi', 'p2'));
    await assertFails(readImage('chi', 'p2'));
  });

  test('a pending request is not enough', async () => {
    await seedFriendship('an', 'chi', 'pending', 'chi');
    await seedPhoto('p1', 'an', ['chi']);
    await assertFails(read('chi', 'p1'));
    await assertFails(readImage('chi', 'p1'));
  });

  test('nobody lists all photos', async () => {
    await seedPhoto('p1', 'an', ['binh']);
    await assertFails(getDocs(collection(db('binh'), 'photos')));
    await assertFails(
      getDocs(query(collection(db('binh'), 'photos'), where('to', 'array-contains', 'binh'))),
    );
  });

  test('an expired photo is closed to friends but not to its owner', async () => {
    await seedPhoto('old', 'an', ['binh'], { expiresAt: at(-MINUTE) });
    await assertFails(read('binh', 'old'));
    await assertFails(readImage('binh', 'old'));
    await assertSucceeds(read('an', 'old'));
    await assertSucceeds(readImage('an', 'old'));
    await assertSucceeds(
      getDocs(query(collection(db('an'), 'photos'), where('owner', '==', 'an'))),
    );
    // A question that would include expired photos is refused.
    await assertFails(
      getDocs(
        query(
          collection(db('binh'), 'photos'),
          where('owner', '==', 'an'),
          where('to', 'array-contains', 'binh'),
        ),
      ),
    );
  });

  test('a block in either direction closes the photos', async () => {
    await seedPhoto('p1', 'an', ['binh']);
    for (const [a, b] of [['an', 'binh'], ['binh', 'an']]) {
      await block(a, b);
      await assertFails(read('binh', 'p1'));
      await assertFails(readImage('binh', 'p1'));
      await assertFails(getDocs(feedQuery(db('binh'), 'an', 'binh')));
      await seed((store) => deleteDoc(doc(store, 'blocks', a, 'blocked', b)));
    }
    await assertSucceeds(read('binh', 'p1'));
  });

  test('nobody edits a photo, and only the owner deletes it', async () => {
    await seedPhoto('p1', 'an', ['binh']);
    await assertFails(updateDoc(doc(db('an'), 'photos', 'p1'), { caption: 'new' }));
    await assertFails(updateDoc(doc(db('binh'), 'photos', 'p1'), { caption: 'new' }));
    await assertFails(
      setDoc(doc(db('an'), 'photos', 'p1', 'blob', 'image'), { data: image(10) }),
    );
    await assertFails(setDoc(doc(db('binh'), 'photos', 'p1', 'blob', 'image'), { data: image(1) }));
    await assertFails(deleteDoc(doc(db('binh'), 'photos', 'p1')));
    await assertFails(deleteDoc(doc(db('binh'), 'photos', 'p1', 'blob', 'image')));

    const store = db('an');
    const batch = writeBatch(store);
    batch.delete(doc(store, 'photos', 'p1', 'blob', 'image'));
    batch.delete(doc(store, 'photos', 'p1'));
    await assertSucceeds(batch.commit());
  });

  test('reactions: one per viewer, seen by the owner and that viewer only', async () => {
    await seedFriendship('an', 'chi');
    await seedPhoto('p1', 'an', ['binh', 'chi']);
    const mine = (who, viewer = who) => doc(db(who), 'photos', 'p1', 'reactions', viewer);
    const react = (who, kind, viewer = who) =>
      setDoc(mine(who, viewer), { kind, at: serverTimestamp() });

    await assertSucceeds(react('binh', 'fire'));
    await assertSucceeds(react('binh', 'great'));
    await assertFails(react('binh', 'boo'));
    await assertFails(react('chi', 'fire', 'binh'));
    await assertFails(react('an', 'fire'));
    await assertSucceeds(getDoc(mine('binh')));
    await assertSucceeds(getDocs(collection(db('an'), 'photos', 'p1', 'reactions')));
    await assertFails(getDoc(mine('chi', 'binh')));
    await assertFails(getDocs(collection(db('chi'), 'photos', 'p1', 'reactions')));
    await assertSucceeds(deleteDoc(mine('binh')));
  });

  test('the app deletes a photo with its reactions in one batch', async () => {
    await seedPhoto('p1', 'an', ['binh']);
    await seed((store) =>
      setDoc(doc(store, 'photos', 'p1', 'reactions', 'binh'), { kind: 'fire', at: at(0) }),
    );
    const store = db('an');
    const batch = writeBatch(store);
    batch.delete(doc(store, 'photos', 'p1', 'reactions', 'binh'));
    batch.delete(doc(store, 'photos', 'p1', 'blob', 'image'));
    batch.delete(doc(store, 'photos', 'p1'));
    await assertSucceeds(batch.commit());
  });

  test('a viewer can drop a reaction after the photo is gone', async () => {
    const store = db('binh');
    const batch = writeBatch(store);
    batch.delete(doc(store, 'photos', 'gone', 'reactions', 'binh'));
    batch.delete(doc(store, 'reactionsGiven', 'binh', 'items', 'gone'));
    await assertSucceeds(batch.commit());
    await assertFails(getDocs(collection(db('an'), 'reactionsGiven', 'binh', 'items')));
  });
});

describe('milestones and confirmation', () => {
  const shown = { title: 'Chạy 5 km', category: 'health', achievedAt: '2026-11-30', friendConfirmed: false };
  const ask = (owner, friend, extra = {}) =>
    setDoc(doc(db(owner), 'confirmRequests', `${owner}_m1`), {
      owner,
      friend,
      milestoneId: 'm1',
      title: 'Chạy 5 km',
      category: 'health',
      achievedAt: '2026-11-30',
      status: 'pending',
      createdAt: serverTimestamp(),
      ...extra,
    });
  const answer = (who, status = 'confirmed') =>
    updateDoc(doc(db(who), 'confirmRequests', 'an_m1'), { status, respondedAt: serverTimestamp() });

  test('chosen milestones are for friends only', async () => {
    await assertSucceeds(setDoc(doc(db('an'), 'publicMilestones', 'an', 'items', 'm1'), shown));
    await assertSucceeds(getDocs(collection(db('binh'), 'publicMilestones', 'an', 'items')));
    await assertFails(getDocs(collection(db('chi'), 'publicMilestones', 'an', 'items')));
    await assertFails(setDoc(doc(db('binh'), 'publicMilestones', 'an', 'items', 'm2'), shown));
  });

  test('a request goes to an accepted friend, who alone answers once', async () => {
    await assertFails(ask('an', 'chi'));
    await assertFails(ask('an', 'binh', { status: 'confirmed' }));
    await assertSucceeds(ask('an', 'binh'));
    await assertFails(answer('an'));
    await assertFails(answer('chi'));
    await assertFails(getDoc(doc(db('chi'), 'confirmRequests', 'an_m1')));
    await assertSucceeds(answer('binh'));
    await assertFails(answer('binh', 'declined'));
  });

  test('both sides list their own requests', async () => {
    await assertSucceeds(ask('an', 'binh'));
    const by = (who, field, uid) =>
      getDocs(query(collection(db(who), 'confirmRequests'), where(field, '==', uid)));
    await assertSucceeds(by('an', 'owner', 'an'));
    await assertFails(by('chi', 'owner', 'an'));
  });

  test('a request older than 7 days cannot be answered', async () => {
    await seed((store) =>
      setDoc(doc(store, 'confirmRequests', 'an_m1'), {
        owner: 'an',
        friend: 'binh',
        status: 'pending',
        createdAt: at(-8 * 24 * HOUR),
      }),
    );
    await assertFails(answer('binh'));
  });
});

// The queries and batches lib/services/firestore_friends_store.dart runs.
describe('what the app itself asks for', () => {
  const mineWhere = (uid, name, field, value = uid) =>
    getDocs(query(collection(db(uid), name), where(field, '==', value)));

  const pending = (owner, friend) =>
    seed((store) =>
      setDoc(doc(store, 'confirmRequests', `${owner}_m1`), {
        owner,
        friend,
        milestoneId: 'm1',
        title: 'M',
        category: 'study',
        achievedAt: '2026-11-30',
        status: 'pending',
        createdAt: at(-HOUR),
      }),
    );

  const sentToMe = (who, owner, friend = who) =>
    getDocs(
      query(
        collection(db(who), 'confirmRequests'),
        where('friend', '==', friend),
        where('owner', '==', owner),
      ),
    );

  test('requests sent to me, asked one friend at a time', async () => {
    await pending('an', 'binh');
    await assertSucceeds(sentToMe('binh', 'an'));
    // Also when there are none.
    await assertSucceeds(sentToMe('binh', 'chi'));
    await assertFails(sentToMe('chi', 'an', 'binh'));
    // Without naming the sender the rules cannot check blocks, so it is refused.
    await assertFails(mineWhere('binh', 'confirmRequests', 'friend'));
  });

  test('own lists: photos, reports, blocks and reactions, also when empty', async () => {
    await assertSucceeds(mineWhere('chi', 'photos', 'owner'));
    await assertSucceeds(mineWhere('chi', 'reports', 'reporter'));
    await assertSucceeds(mineWhere('chi', 'confirmRequests', 'owner'));
    await assertSucceeds(getDocs(collection(db('chi'), 'blocks', 'chi', 'blocked')));
    await assertSucceeds(getDocs(collection(db('chi'), 'reactionsGiven', 'chi', 'items')));
    await assertSucceeds(getDocs(collection(db('chi'), 'publicMilestones', 'chi', 'items')));
  });

  test('reading what does not exist yet', async () => {
    await assertSucceeds(getDoc(doc(db('dung'), 'friendPrivate', 'dung')));
    await assertSucceeds(getDoc(doc(db('dung'), 'shareProfiles', 'dung')));
    await assertSucceeds(getDoc(doc(db('chi'), 'usernames', 'khong.co')));
  });

  test('reacting writes the reaction and the own list together', async () => {
    await seedPhoto('p1', 'an', ['binh']);
    const store = db('binh');
    const batch = writeBatch(store);
    batch.set(doc(store, 'photos', 'p1', 'reactions', 'binh'), {
      kind: 'fire',
      at: serverTimestamp(),
    });
    batch.set(doc(store, 'reactionsGiven', 'binh', 'items', 'p1'), { at: serverTimestamp() });
    await assertSucceeds(batch.commit());
    await assertSucceeds(getDoc(doc(store, 'photos', 'p1', 'reactions', 'binh')));
  });

  test('an account removes everything it owns, consent last', async () => {
    const store = db('an');
    await seed(async (admin) => {
      await setDoc(doc(admin, 'publicMilestones', 'an', 'items', 'm1'), { title: 'M' });
      await setDoc(doc(admin, 'reports', 'r1'), { reporter: 'an', target: 'binh' });
      await setDoc(doc(admin, 'blocks', 'an', 'blocked', 'chi'), { at: at(0) });
    });
    await pending('an', 'binh');
    await assertSucceeds(deleteDoc(doc(store, 'publicMilestones', 'an', 'items', 'm1')));
    await assertSucceeds(deleteDoc(doc(store, 'confirmRequests', 'an_m1')));
    await assertSucceeds(deleteDoc(doc(store, 'friendships', pair('an', 'binh'))));
    await assertSucceeds(deleteDoc(doc(store, 'blocks', 'an', 'blocked', 'chi')));
    await assertSucceeds(deleteDoc(doc(store, 'reports', 'r1')));
    const batch = writeBatch(store);
    batch.delete(doc(store, 'usernames', 'an.hoc'));
    batch.delete(doc(store, 'inviteCodes', codes.an));
    batch.delete(doc(store, 'shareProfiles', 'an'));
    batch.delete(doc(store, 'friendPrivate', 'an'));
    await assertSucceeds(batch.commit());
    // The name is free again.
    await assertSucceeds(getDoc(doc(db('binh'), 'usernames', 'an.hoc')));
  });

  test('removing what is already gone is harmless, removing what is not yours is not', async () => {
    await assertSucceeds(deleteDoc(doc(db('an'), 'friendships', pair('an', 'chi'))));
    await assertSucceeds(deleteDoc(doc(db('an'), 'confirmRequests', 'an_none')));
    await pending('an', 'binh');
    await assertFails(deleteDoc(doc(db('chi'), 'confirmRequests', 'an_m1')));
    await assertFails(deleteDoc(doc(db('chi'), 'friendships', pair('an', 'binh'))));
  });

  test('a join refused for a taken name can check why and leaves nothing', async () => {
    const store = db('dung');
    const consent = doc(store, 'friendPrivate', 'dung');
    const batch = writeBatch(store);
    batch.set(consent, { over13: true, consentAt: serverTimestamp() });
    batch.set(doc(store, 'usernames', 'an.hoc'), { uid: 'dung' });
    await assertFails(batch.commit());
    await assertSucceeds(setDoc(consent, { over13: true, consentAt: serverTimestamp() }));
    await assertSucceeds(getDoc(doc(store, 'usernames', 'an.hoc')));
    await assertSucceeds(deleteDoc(consent));
  });

  test('the friend cannot read a request after a block', async () => {
    await pending('an', 'binh');
    await block('an', 'binh');
    await assertFails(getDoc(doc(db('binh'), 'confirmRequests', 'an_m1')));
    await assertFails(sentToMe('binh', 'an'));
  });
});

describe('reports', () => {
  const report = (who, extra = {}) =>
    setDoc(doc(db(who), 'reports', 'r1'), {
      reporter: who,
      target: 'an',
      photoId: 'p1',
      reason: 'bad_photo',
      createdAt: serverTimestamp(),
      ...extra,
    });

  test('written and read by the reporter only, never edited', async () => {
    await assertFails(report('binh', { reporter: 'chi' }));
    await assertFails(report('binh', { reason: 'because' }));
    await assertSucceeds(report('binh'));
    await assertSucceeds(getDoc(doc(db('binh'), 'reports', 'r1')));
    await assertFails(getDoc(doc(db('an'), 'reports', 'r1')));
    await assertFails(updateDoc(doc(db('binh'), 'reports', 'r1'), { reason: 'other' }));
    await assertFails(deleteDoc(doc(db('an'), 'reports', 'r1')));
    await assertSucceeds(deleteDoc(doc(db('binh'), 'reports', 'r1')));
  });
});

// Spec 038 phase 5: every `allow` of firestore.rules, once where it must pass and once where it
// must fail. `an` and `binh` are friends, `chi` joined but is a stranger, `dung` never joined.
describe('every rule, both ways', () => {
  const ref = (uid, ...path) => doc(db(uid), ...path);
  const anyone = (...path) => doc(guest(), ...path);

  test('friendPrivate: only the owner reads and deletes; consent is written once', async () => {
    await assertSucceeds(getDoc(ref('an', 'friendPrivate', 'an')));
    await assertFails(getDoc(ref('binh', 'friendPrivate', 'an')));
    await assertFails(getDoc(anyone('friendPrivate', 'an')));
    await assertFails(updateDoc(ref('an', 'friendPrivate', 'an'), { over13: false }));
    await assertFails(setDoc(ref('binh', 'friendPrivate', 'dung'), {
      over13: true, consentAt: serverTimestamp() }));
    await assertFails(deleteDoc(ref('binh', 'friendPrivate', 'an')));
    await assertSucceeds(deleteDoc(ref('an', 'friendPrivate', 'an')));
  });

  test('shareProfiles: no listing, only the owner updates and deletes', async () => {
    await assertSucceeds(getDoc(ref('an', 'shareProfiles', 'an')));
    await assertSucceeds(getDoc(ref('binh', 'shareProfiles', 'an')));
    await assertFails(getDoc(anyone('shareProfiles', 'an')));
    await assertFails(getDocs(collection(db('binh'), 'shareProfiles')));
    await assertSucceeds(setDoc(ref('an', 'shareProfiles', 'an'), profile('an', { shareName: 'An' })));
    await assertFails(setDoc(ref('binh', 'shareProfiles', 'an'), profile('an')));
    await assertFails(setDoc(ref('an', 'shareProfiles', 'an'), profile('an', { shareName: '' })));
    await assertFails(setDoc(ref('an', 'shareProfiles', 'an'), profile('an', { shareName: 'x'.repeat(31) })));
    await assertFails(deleteDoc(ref('binh', 'shareProfiles', 'an')));
    await assertSucceeds(deleteDoc(ref('an', 'shareProfiles', 'an')));
  });

  for (const [name, key, free] of [
    ['usernames', 'an.hoc', 'dung.hoc'],
    ['inviteCodes', codes.an, codes.dung],
  ]) {
    test(`${name}: exact get by joined users; create and delete only your own`, async () => {
      await assertSucceeds(getDoc(ref('chi', name, key)));
      await assertFails(getDoc(ref('dung', name, key)));
      await assertFails(getDoc(anyone(name, key)));
      await assertFails(getDocs(collection(db('chi'), name)));
      // Never without consent, never for someone else, never overwritten.
      await assertFails(setDoc(ref('dung', name, free), { uid: 'dung' }));
      await assertFails(setDoc(ref('chi', name, free), { uid: 'dung' }));
      await assertFails(setDoc(ref('chi', name, key), { uid: 'chi' }));
      await assertFails(deleteDoc(ref('chi', name, key)));
      await assertSucceeds(deleteDoc(ref('an', name, key)));
    });
  }

  test('friendships: members only read, change and delete', async () => {
    const id = pair('an', 'binh');
    await assertSucceeds(getDoc(ref('binh', 'friendships', id)));
    await assertFails(getDoc(ref('chi', 'friendships', id)));
    await assertFails(getDoc(anyone('friendships', id)));
    await assertFails(updateDoc(ref('binh', 'friendships', id), { status: 'pending' }));
    await assertFails(deleteDoc(ref('chi', 'friendships', id)));
    await assertSucceeds(deleteDoc(ref('binh', 'friendships', id)));
  });

  test('blocks: written, read and removed by the blocker only', async () => {
    const mine = ['blocks', 'an', 'blocked', 'chi'];
    await assertSucceeds(setDoc(ref('an', ...mine), { at: serverTimestamp() }));
    await assertFails(setDoc(ref('chi', 'blocks', 'an', 'blocked', 'binh'), { at: serverTimestamp() }));
    await assertFails(setDoc(ref('an', 'blocks', 'an', 'blocked', 'an'), { at: serverTimestamp() }));
    await assertFails(setDoc(ref('an', ...mine), { at: serverTimestamp(), why: 'x' }));
    await assertSucceeds(getDoc(ref('an', ...mine)));
    await assertFails(getDoc(ref('chi', ...mine)));
    await assertFails(deleteDoc(ref('chi', ...mine)));
    await assertSucceeds(deleteDoc(ref('an', ...mine)));
  });

  test('photos: nobody signed out, nobody in another name, the image only by its owner', async () => {
    await seedPhoto('p1', 'an', ['binh']);
    await assertFails(getDoc(anyone('photos', 'p1')));
    await assertFails(getDoc(anyone('photos', 'p1', 'blob', 'image')));
    await assertFails(getDoc(ref('chi', 'photos', 'p1', 'blob', 'image')));
    await assertSucceeds(getDoc(ref('binh', 'photos', 'p1', 'blob', 'image')));
    await assertFails(setDoc(ref('binh', 'photos', 'p2'), photo('an', ['binh'])));
    await assertFails(setDoc(ref('binh', 'photos', 'p1', 'blob', 'image'), { data: image(10) }));
    await assertFails(setDoc(ref('an', 'photos', 'p1', 'blob', 'image'), { data: 'not bytes' }));
    await assertFails(setDoc(ref('an', 'photos', 'p1', 'blob', 'image'), { data: image(1), x: 1 }));
    await assertFails(deleteDoc(ref('binh', 'photos', 'p1', 'blob', 'image')));
    await assertFails(deleteDoc(ref('binh', 'photos', 'p1')));
    await assertSucceeds(deleteDoc(ref('an', 'photos', 'p1', 'blob', 'image')));
    await assertSucceeds(deleteDoc(ref('an', 'photos', 'p1')));
  });

  test('reactions: a chosen friend only, three kinds, never on your own photo', async () => {
    await seedPhoto('p1', 'an', ['binh']);
    const mine = ['photos', 'p1', 'reactions', 'binh'];
    const react = (kind) => ({ kind, at: serverTimestamp() });
    await assertFails(setDoc(ref('binh', ...mine), react('love')));
    await assertFails(setDoc(ref('binh', ...mine), { ...react('fire'), note: 'x' }));
    await assertFails(setDoc(ref('an', 'photos', 'p1', 'reactions', 'an'), react('fire')));
    await assertFails(setDoc(ref('chi', 'photos', 'p1', 'reactions', 'chi'), react('fire')));
    for (const kind of ['fire', 'cheer', 'great']) {
      await assertSucceeds(setDoc(ref('binh', ...mine), react(kind)));
    }
    await assertSucceeds(getDoc(ref('an', ...mine)));
    await assertFails(getDoc(ref('chi', ...mine)));
    await assertFails(getDoc(anyone(...mine)));
    await assertSucceeds(getDocs(collection(db('an'), 'photos', 'p1', 'reactions')));
    await assertFails(getDocs(collection(db('binh'), 'photos', 'p1', 'reactions')));
    await assertFails(deleteDoc(ref('chi', ...mine)));
    // The owner may remove it, as when the photo is deleted.
    await assertSucceeds(deleteDoc(ref('an', ...mine)));
  });

  test('reactionsGiven: the list of the viewer alone', async () => {
    const mine = ['reactionsGiven', 'binh', 'items', 'p1'];
    await assertSucceeds(setDoc(ref('binh', ...mine), { at: serverTimestamp() }));
    await assertSucceeds(getDoc(ref('binh', ...mine)));
    await assertFails(getDoc(ref('an', ...mine)));
    await assertFails(setDoc(ref('an', ...mine), { at: serverTimestamp() }));
    await assertFails(deleteDoc(ref('an', ...mine)));
    await assertSucceeds(deleteDoc(ref('binh', ...mine)));
  });

  test('publicMilestones: written by the owner, read by friends', async () => {
    const path = ['publicMilestones', 'an', 'items', 'm1'];
    const item = { title: 'Đạt', category: 'study', achievedAt: at(-HOUR), friendConfirmed: false };
    await assertSucceeds(setDoc(ref('an', ...path), item));
    await assertFails(setDoc(ref('binh', ...path), item));
    await assertFails(setDoc(ref('an', ...path), { ...item, extra: 1 }));
    await assertFails(setDoc(ref('an', ...path), { ...item, title: '' }));
    await assertSucceeds(getDoc(ref('binh', ...path)));
    await assertFails(getDoc(ref('chi', ...path)));
    await assertFails(getDoc(anyone(...path)));
    await assertFails(deleteDoc(ref('binh', ...path)));
    await assertSucceeds(deleteDoc(ref('an', ...path)));
  });

  test('confirmRequests: between the two friends only', async () => {
    const id = 'an_m1';
    const request = {
      owner: 'an', friend: 'binh', milestoneId: 'm1', title: 'Đạt', category: 'study',
      achievedAt: at(-HOUR), status: 'pending', createdAt: serverTimestamp(),
    };
    await assertFails(setDoc(ref('binh', 'confirmRequests', id), request));
    await assertFails(setDoc(ref('an', 'confirmRequests', id), { ...request, friend: 'chi' }));
    await assertSucceeds(setDoc(ref('an', 'confirmRequests', id), request));
    await assertFails(getDoc(ref('chi', 'confirmRequests', id)));
    await assertFails(updateDoc(ref('an', 'confirmRequests', id), {
      status: 'confirmed', respondedAt: serverTimestamp() }));
    await assertFails(updateDoc(ref('binh', 'confirmRequests', id), {
      status: 'confirmed', respondedAt: serverTimestamp(), title: 'khác' }));
    await assertFails(deleteDoc(ref('chi', 'confirmRequests', id)));
    await assertSucceeds(deleteDoc(ref('binh', 'confirmRequests', id)));
  });

  test('reports: valid reasons only, never changed, private to the reporter', async () => {
    const path = ['reports', 'r1'];
    const report = {
      reporter: 'binh', target: 'an', photoId: null, reason: 'bullying',
      createdAt: serverTimestamp(),
    };
    await assertFails(setDoc(ref('chi', ...path), report));
    await assertFails(setDoc(ref('binh', ...path), { ...report, reason: 'because' }));
    await assertFails(setDoc(ref('binh', ...path), { ...report, text: 'x' }));
    await assertSucceeds(setDoc(ref('binh', ...path), report));
    await assertSucceeds(getDoc(ref('binh', ...path)));
    await assertFails(getDoc(ref('an', ...path)));
    await assertFails(updateDoc(ref('binh', ...path), { reason: 'other' }));
    await assertFails(deleteDoc(ref('an', ...path)));
    await assertSucceeds(deleteDoc(ref('binh', ...path)));
  });

  test('anything not listed is closed, and signed-out visitors get nothing', async () => {
    await assertFails(getDoc(ref('an', 'groupChats', 'g1')));
    await assertFails(setDoc(ref('an', 'groupChats', 'g1'), { name: 'x' }));
    await assertFails(setDoc(ref('an', 'photos', 'p1', 'comments', 'c1'), { text: 'x' }));
    await assertFails(getDoc(anyone('users', 'an', 'records', 'x')));
    await assertFails(setDoc(anyone('reports', 'r9'), { reason: 'other' }));
  });
});

// ---------- 6.4 Study groups (spec 038 phase 6, ADR-0025) ----------
// `an` and `binh` are admins of g1, `chi` is a member, `dung` joined friend sharing but not the
// group. `an` and `chi` are friends.
describe('study groups', () => {
  const ref = (uid, ...path) => doc(db(uid), ...path);

  const groupDoc = (extra = {}) => ({
    name: 'HCMUS K25',
    color: 'blue',
    joinMode: 'invite',
    ownerUid: 'an',
    adminUids: ['an', 'binh'],
    memberCount: 3,
    createdAt: at(-HOUR),
    ...extra,
  });
  const achievement = (extra = {}) => ({
    title: 'Trung bình từ 9',
    type: 'avg_gte',
    threshold: 9,
    grade: 0,
    itemId: 'glasses',
    createdAt: at(-HOUR),
    ...extra,
  });
  const claim = (uid, extra = {}) => ({
    claimantUid: uid,
    claimantName: uid.toUpperCase(),
    achievementId: 'a1',
    entries: [{ subject: 'Toán', credits: 4, grade: 9.5 }],
    computedAvg: 9.5,
    status: 'pending',
    createdAt: serverTimestamp(),
    ...extra,
  });

  beforeEach(async () => {
    await join(db('dung'), 'dung');
    await seedFriendship('an', 'chi');
    await seed(async (store) => {
      await setDoc(doc(store, 'groups', 'g1'), groupDoc());
      await setDoc(doc(store, 'groups', 'g1', 'private', 'join'), { code: 'SECRET1234' });
      for (const uid of ['an', 'binh', 'chi']) {
        await setDoc(doc(store, 'groups', 'g1', 'members', uid), { name: uid, joinedAt: at(-HOUR) });
      }
      await setDoc(doc(store, 'groups', 'g1', 'achievements', 'a1'), achievement());
    });
  });

  const submit = (uid, extra = {}, size = 1000) => {
    const store = db(uid);
    const batch = writeBatch(store);
    batch.set(doc(store, 'groups', 'g1', 'claims', `${uid}_a1`), claim(uid, extra));
    batch.set(doc(store, 'groups', 'g1', 'claims', `${uid}_a1`, 'proof', 'image'), {
      data: image(size),
    });
    return batch.commit();
  };

  /** The approval batch the app writes; `parts` lets a test leave pieces out or change them. */
  const approve = (admin, uid, parts = {}) => {
    const store = db(admin);
    const batch = writeBatch(store);
    const cid = `${uid}_a1`;
    batch.update(doc(store, 'groups', 'g1', 'claims', cid), {
      status: 'approved',
      reviewedBy: admin,
      decidedAt: serverTimestamp(),
    });
    if (parts.keepProof !== true) {
      batch.delete(doc(store, 'groups', 'g1', 'claims', cid, 'proof', 'image'));
    }
    const base = { title: 'Trung bình từ 9', itemId: parts.itemId ?? 'glasses' };
    batch.set(doc(store, 'groups', 'g1', 'awards', cid), {
      uid, name: uid, achievementId: 'a1', ...base, awardedAt: serverTimestamp(),
    });
    batch.set(doc(store, 'titles', uid, 'items', 'g1_a1'), {
      groupId: 'g1', groupName: 'HCMUS K25', achievementId: 'a1', ...base,
      worn: false, ...parts.titleExtra,
    });
    batch.set(doc(store, 'awardCards', `g1_${uid}_a1`), {
      owner: uid, ownerName: uid, groupId: 'g1', groupName: 'HCMUS K25', achievementId: 'a1',
      ...base, createdAt: serverTimestamp(), expiresAt: at(24 * HOUR),
    });
    return batch.commit();
  };

  test('after leaving, a student can still delete their own claim, line and title', async () => {
    await assertSucceeds(submit('chi'));
    await assertSucceeds(approve('an', 'chi'));
    const store = db('chi');
    const batch = writeBatch(store);
    batch.update(doc(store, 'groups', 'g1'), { memberCount: 2 });
    batch.delete(doc(store, 'groups', 'g1', 'members', 'chi'));
    await assertSucceeds(batch.commit());
    await assertFails(getDoc(ref('chi', 'groups', 'g1')));
    const erase = writeBatch(store);
    erase.delete(doc(store, 'groups', 'g1', 'claims', 'chi_a1', 'proof', 'image'));
    erase.delete(doc(store, 'groups', 'g1', 'claims', 'chi_a1'));
    await assertSucceeds(erase.commit());
    await assertSucceeds(deleteDoc(ref('chi', 'groups', 'g1', 'awards', 'chi_a1')));
    await assertSucceeds(deleteDoc(ref('chi', 'titles', 'chi', 'items', 'g1_a1')));
  });

  test('only accepted friends read the titles and the list of groups', async () => {
    await assertSucceeds(submit('chi'));
    await assertSucceeds(approve('an', 'chi'));
    await seed(async (store) => {
      await setDoc(doc(store, 'groupMemberships', 'chi', 'items', 'g1'), {
        name: 'HCMUS K25', color: 'blue',
      });
    });
    // Started one at a time, so a refusal is always awaited.
    const reads = (uid) => [
      () => getDoc(ref(uid, 'titles', 'chi', 'items', 'g1_a1')),
      () => getDocs(collection(db(uid), 'titles', 'chi', 'items')),
      () => getDocs(collection(db(uid), 'groupMemberships', 'chi', 'items')),
    ];
    // `an` and `chi` are friends.
    for (const read of reads('an')) await assertSucceeds(read());
    for (const read of reads('chi')) await assertSucceeds(read());
    // `binh` shares the group but is not a friend; `dung` is a stranger.
    for (const uid of ['binh', 'dung']) {
      for (const read of reads(uid)) await assertFails(read());
    }
    // Never writable by a friend, and the claim stays closed to them outside the group's admins.
    await assertFails(updateDoc(ref('an', 'titles', 'chi', 'items', 'g1_a1'), { worn: true }));
    await assertFails(deleteDoc(ref('an', 'titles', 'chi', 'items', 'g1_a1')));
    // A pending request is not enough, and a block ends it.
    await seedFriendship('an', 'chi', 'pending');
    for (const read of reads('an')) await assertFails(read());
    await seedFriendship('an', 'chi');
    await seed(async (store) => {
      await setDoc(doc(store, 'blocks', 'chi', 'blocked', 'an'), { createdAt: at(-HOUR) });
    });
    for (const read of reads('an')) await assertFails(read());
  });

  test('the name a student copies for friends must be the group\'s own', async () => {
    const own = ref('chi', 'groupMemberships', 'chi', 'items', 'g1');
    await assertFails(setDoc(own, { name: 'Tên bịa', color: 'blue' }));
    await assertFails(setDoc(own, { name: 'HCMUS K25', color: 'pink' }));
    await assertFails(setDoc(own, { name: 'HCMUS K25', grade: 10 }));
    await assertSucceeds(setDoc(own, { name: 'HCMUS K25', color: 'blue' }));
    await assertFails(updateDoc(own, { name: 'Tên bịa' }));
  });

  test('what friends read holds no join or award time', async () => {
    const own = ref('chi', 'groupMemberships', 'chi', 'items', 'g1');
    await assertFails(setDoc(own, { joinedAt: serverTimestamp() }));
    await assertFails(setDoc(own, { name: 'HCMUS K25', color: 'blue', joinedAt: at(-HOUR) }));
    await assertSucceeds(setDoc(own, {}));
    await assertSucceeds(updateDoc(own, { name: 'HCMUS K25', color: 'blue' }));
    await assertSucceeds(submit('chi'));
    await assertFails(approve('an', 'chi', { titleExtra: { awardedAt: serverTimestamp() } }));
    await assertFails(approve('an', 'chi', { titleExtra: { joinedAt: at(-HOUR) } }));
    await assertSucceeds(approve('an', 'chi'));
    // The join time is only in the group's member list, closed to a friend who is not a member.
    await seedFriendship('chi', 'dung');
    await assertSucceeds(getDocs(collection(db('dung'), 'groupMemberships', 'chi', 'items')));
    await assertFails(getDoc(ref('dung', 'groups', 'g1', 'members', 'chi')));
    await assertFails(getDocs(collection(db('dung'), 'groups', 'g1', 'members')));
  });

  test('a non-member cannot read the group or anything in it', async () => {
    for (const path of [
      ['groups', 'g1'],
      ['groups', 'g1', 'private', 'join'],
      ['groups', 'g1', 'members', 'an'],
      ['groups', 'g1', 'achievements', 'a1'],
    ]) {
      await assertFails(getDoc(ref('dung', ...path)));
      await assertFails(getDoc(doc(guest(), ...path)));
      await assertSucceeds(getDoc(ref('chi', ...path)));
    }
    await assertFails(getDocs(collection(db('dung'), 'groups', 'g1', 'members')));
    await assertFails(getDocs(collection(db('dung'), 'groups', 'g1', 'achievements')));
    await assertFails(getDocs(collection(db('dung'), 'groups', 'g1', 'awards')));
    await assertFails(getDocs(collection(db('chi'), 'groups')));
  });

  test('founding a group: yourself as the only admin and member', async () => {
    const found = (uid, extra = {}) => {
      const store = db(uid);
      const batch = writeBatch(store);
      batch.set(doc(store, 'groups', 'g2'), {
        name: 'CLB', color: 'green', joinMode: 'link', ownerUid: uid, adminUids: [uid],
        memberCount: 1, createdAt: serverTimestamp(), ...extra,
      });
      batch.set(doc(store, 'groups', 'g2', 'members', uid), {
        name: uid, joinedAt: serverTimestamp(),
      });
      batch.set(doc(store, 'groups', 'g2', 'private', 'join'), { code: 'ABCDEFGH12' });
      batch.set(doc(store, 'groupMemberships', uid, 'items', 'g2'), {});
      return batch.commit();
    };
    await assertFails(found('chi', { adminUids: ['chi', 'an'] }));
    await assertFails(found('chi', { memberCount: 90 }));
    await assertFails(found('chi', { color: 'gold' }));
    await assertFails(found('chi', { extra: 1 }));
    await assertSucceeds(found('chi'));
  });

  const enter = (uid, member = {}, gid = 'g1', count = 4) => {
    const store = db(uid);
    const batch = writeBatch(store);
    batch.update(doc(store, 'groups', gid), { memberCount: count });
    batch.set(doc(store, 'groups', gid, 'members', uid), {
      name: uid, joinedAt: serverTimestamp(), ...member,
    });
    batch.set(doc(store, 'groupMemberships', uid, 'items', gid), {});
    return batch.commit();
  };

  const invite = (admin, uid, extra = {}) =>
    setDoc(ref(admin, 'groupInvites', `g1_${uid}`), {
      gid: 'g1', uid, groupName: 'HCMUS K25', createdAt: serverTimestamp(), ...extra,
    });

  test('invite only: no entry without an invite, and only an admin invites', async () => {
    await assertFails(enter('dung'));
    await assertFails(enter('dung', { code: 'SECRET1234' }));
    await assertFails(invite('chi', 'dung'));
    await assertFails(invite('an', 'dung', { groupName: 'Khác' }));
    await assertSucceeds(invite('an', 'dung'));
    await assertSucceeds(
      getDocs(query(collection(db('dung'), 'groupInvites'), where('uid', '==', 'dung'))),
    );
    await assertFails(getDoc(ref('chi', 'groupInvites', 'g1_dung')));
    await assertFails(enter('dung', {}, 'g1', 5));
    await assertSucceeds(enter('dung'));
    await assertSucceeds(deleteDoc(ref('dung', 'groupInvites', 'g1_dung')));
  });

  test('by link: only with the group\'s code', async () => {
    await seed((store) => updateDoc(doc(store, 'groups', 'g1'), { joinMode: 'link' }));
    await assertFails(enter('dung'));
    await assertFails(enter('dung', { code: 'WRONGCODE1' }));
    await assertSucceeds(enter('dung', { code: 'SECRET1234' }));
  });

  test('the 151st member cannot enter, and the count cannot be set alone', async () => {
    await seed((store) =>
      updateDoc(doc(store, 'groups', 'g1'), { joinMode: 'link', memberCount: 150 }),
    );
    await assertFails(enter('dung', { code: 'SECRET1234' }, 'g1', 151));
    await assertFails(updateDoc(ref('chi', 'groups', 'g1'), { memberCount: 3 }));
    await assertFails(updateDoc(ref('an', 'groups', 'g1'), { memberCount: 3 }));
  });

  test('leaving takes yourself out and never leaves a group without an admin', async () => {
    const leave = (uid, extra) => {
      const store = db(uid);
      const batch = writeBatch(store);
      batch.update(doc(store, 'groups', 'g1'), { memberCount: 2, ...extra });
      batch.delete(doc(store, 'groups', 'g1', 'members', uid));
      batch.delete(doc(store, 'groupMemberships', uid, 'items', 'g1'));
      return batch.commit();
    };
    await assertFails(deleteDoc(ref('an', 'groups', 'g1', 'members', 'chi')));
    await assertFails(leave('chi', { adminUids: ['an'] }));
    await assertFails(leave('an', { adminUids: [] }));
    await assertSucceeds(leave('an', { adminUids: ['binh'] }));
  });

  test('admins: add one member at a time, step down only yourself, 1 to 5', async () => {
    const set = (uid, adminUids) => updateDoc(ref(uid, 'groups', 'g1'), { adminUids });
    await assertFails(set('chi', ['an', 'binh', 'chi']));
    await assertFails(set('an', ['an']));
    await assertFails(set('an', ['an', 'binh', 'dung']));
    await assertFails(set('an', []));
    await assertSucceeds(set('an', ['an', 'binh', 'chi']));
    await assertSucceeds(set('chi', ['an', 'binh']));
    await assertFails(updateDoc(ref('chi', 'groups', 'g1'), { name: 'Tên khác' }));
    await assertSucceeds(updateDoc(ref('an', 'groups', 'g1'), { name: 'Tên khác' }));
  });

  test('a member cannot create, edit or delete an achievement', async () => {
    await assertFails(setDoc(ref('chi', 'groups', 'g1', 'achievements', 'a2'), achievement()));
    await assertFails(updateDoc(ref('chi', 'groups', 'g1', 'achievements', 'a1'), { threshold: 1 }));
    await assertFails(deleteDoc(ref('chi', 'groups', 'g1', 'achievements', 'a1')));
    await assertFails(setDoc(ref('an', 'groups', 'g1', 'achievements', 'a2'),
      achievement({ itemId: 'crown' })));
    await assertFails(setDoc(ref('an', 'groups', 'g1', 'achievements', 'a2'),
      achievement({ type: 'rank' })));
    await assertSucceeds(setDoc(ref('an', 'groups', 'g1', 'achievements', 'a2'), achievement()));
    await assertSucceeds(deleteDoc(ref('an', 'groups', 'g1', 'achievements', 'a2')));
  });

  test('a claim needs its photo, two admins, your own name and at most 300 KB', async () => {
    await assertFails(setDoc(ref('chi', 'groups', 'g1', 'claims', 'chi_a1'), claim('chi')));
    await assertFails(submit('chi', { claimantUid: 'an' }));
    await assertFails(submit('chi', { status: 'approved' }));
    await assertFails(submit('chi', { entries: [] }));
    await assertFails(submit('chi', {}, 307201));
    await assertFails(submit('dung'));
    await seed((store) => updateDoc(doc(store, 'groups', 'g1'), { adminUids: ['an'] }));
    await assertFails(submit('chi'));
    await seed((store) => updateDoc(doc(store, 'groups', 'g1'), { adminUids: ['an', 'binh'] }));
    await assertSucceeds(submit('chi', {}, 307200));
    await assertFails(submit('chi'), 'one open claim at a time');
  });

  test('others\' claims and photos are closed to members; admins read both', async () => {
    await submit('chi');
    await seed(async (store) => {
      await setDoc(doc(store, 'groups', 'g1', 'members', 'dung'), { name: 'd', joinedAt: at(0) });
    });
    const claimPath = ['groups', 'g1', 'claims', 'chi_a1'];
    const proof = [...claimPath, 'proof', 'image'];
    await assertFails(getDoc(ref('dung', ...claimPath)));
    await assertFails(getDoc(ref('dung', ...proof)));
    await assertFails(getDocs(collection(db('dung'), 'groups', 'g1', 'claims')));
    await assertSucceeds(getDoc(ref('chi', ...claimPath)));
    await assertFails(getDoc(ref('chi', ...proof)), 'not even the claimant');
    await assertSucceeds(getDoc(ref('an', ...claimPath)));
    await assertSucceeds(getDoc(ref('an', ...proof)));
    await assertSucceeds(getDocs(query(collection(db('an'), 'groups', 'g1', 'claims'),
      where('status', '==', 'pending'))));
    await assertSucceeds(getDocs(query(collection(db('chi'), 'groups', 'g1', 'claims'),
      where('claimantUid', '==', 'chi'))));
    // Nothing of your own claim yet: asking is allowed and finds nothing.
    await assertSucceeds(getDoc(ref('dung', 'groups', 'g1', 'claims', 'dung_a1')));
  });

  test('an admin cannot approve or read their own claim\'s photo', async () => {
    await submit('an');
    await assertFails(getDoc(ref('an', 'groups', 'g1', 'claims', 'an_a1', 'proof', 'image')));
    await assertFails(approve('an', 'an'));
    await assertFails(updateDoc(ref('an', 'groups', 'g1', 'claims', 'an_a1'), {
      status: 'approved', reviewedBy: 'an', decidedAt: serverTimestamp() }));
    await assertSucceeds(approve('binh', 'an'));
  });

  test('approval is one batch; it deletes the photo and writes title, line and card', async () => {
    await submit('chi');
    await assertFails(approve('binh', 'chi', { keepProof: true }));
    await assertFails(approve('binh', 'chi', { itemId: 'cap' }));
    await assertFails(approve('dung', 'chi'));
    await assertSucceeds(approve('binh', 'chi'));
    await assertSucceeds(getDoc(ref('chi', 'titles', 'chi', 'items', 'g1_a1')));
    await assertFails(approve('an', 'chi'), 'decided once');
  });

  test('a member or a stranger cannot write a title, an award line or a card', async () => {
    await submit('chi');
    const title = {
      groupId: 'g1', groupName: 'HCMUS K25', achievementId: 'a1', title: 'Trung bình từ 9',
      itemId: 'glasses', worn: false,
    };
    await assertFails(setDoc(ref('chi', 'titles', 'chi', 'items', 'g1_a1'), title));
    await assertFails(setDoc(ref('dung', 'titles', 'chi', 'items', 'g1_a1'), title));
    // Not even an admin outside the approval.
    await assertFails(setDoc(ref('an', 'titles', 'chi', 'items', 'g1_a1'), title));
    await assertFails(approve('chi', 'chi'));
    await assertFails(setDoc(ref('chi', 'groups', 'g1', 'awards', 'chi_a1'), {
      uid: 'chi', name: 'c', achievementId: 'a1', title: 't', itemId: 'glasses',
      awardedAt: serverTimestamp() }));
  });

  test('the owner only wears or takes off; friends see the card for a day', async () => {
    await submit('chi');
    await approve('binh', 'chi');
    const mine = ['titles', 'chi', 'items', 'g1_a1'];
    await assertSucceeds(updateDoc(ref('chi', ...mine), { worn: true }));
    await assertFails(updateDoc(ref('chi', ...mine), { title: 'Khác' }));
    // Titles are for friends (`an`), not for an admin who is not one (`binh`).
    await assertSucceeds(getDoc(ref('an', ...mine)));
    await assertFails(getDoc(ref('binh', ...mine)));
    const card = ['awardCards', 'g1_chi_a1'];
    await assertSucceeds(getDoc(ref('an', ...card)));
    await assertFails(getDoc(ref('binh', ...card)), 'an admin who is not a friend');
    await assertSucceeds(getDocs(query(collection(db('an'), 'awardCards'),
      where('owner', '==', 'chi'), where('expiresAt', '>', at(5 * MINUTE)),
      orderBy('expiresAt', 'desc'), limit(21))));
    await seed((store) => updateDoc(doc(store, ...card), { expiresAt: at(-MINUTE) }));
    await assertFails(getDoc(ref('an', ...card)));
    await assertFails(deleteDoc(ref('an', ...card)));
    await assertSucceeds(deleteDoc(ref('chi', ...card)));
    await assertSucceeds(deleteDoc(ref('chi', ...mine)));
    await assertSucceeds(deleteDoc(ref('chi', 'groups', 'g1', 'awards', 'chi_a1')));
  });

  test('rejecting needs a reason and deletes the photo; the claim can be sent again', async () => {
    await submit('chi');
    const decide = (extra, keep = false) => {
      const store = db('an');
      const batch = writeBatch(store);
      batch.update(doc(store, 'groups', 'g1', 'claims', 'chi_a1'), {
        status: 'rejected', reviewedBy: 'an', decidedAt: serverTimestamp(), ...extra,
      });
      if (!keep) batch.delete(doc(store, 'groups', 'g1', 'claims', 'chi_a1', 'proof', 'image'));
      return batch.commit();
    };
    await assertFails(decide({}));
    await assertFails(decide({ rejectReason: 'because' }));
    await assertFails(decide({ rejectReason: 'unclear' }, true));
    await assertSucceeds(decide({ rejectReason: 'unclear' }));
    await assertSucceeds(submit('chi'));
    // Too much showing: the photo cannot outlive the rejection.
    await assertFails(decide({ rejectReason: 'uncovered' }, true));
    await assertSucceeds(decide({ rejectReason: 'uncovered' }));
    await assertSucceeds(submit('chi'));
  });

  test('the claimant withdraws, photo gone with it; nobody else can', async () => {
    await submit('chi');
    const withdraw = (uid, keep = false) => {
      const store = db(uid);
      const batch = writeBatch(store);
      batch.update(doc(store, 'groups', 'g1', 'claims', 'chi_a1'), {
        status: 'withdrawn', decidedAt: serverTimestamp(),
      });
      if (!keep) batch.delete(doc(store, 'groups', 'g1', 'claims', 'chi_a1', 'proof', 'image'));
      return batch.commit();
    };
    await assertFails(withdraw('an'));
    await assertFails(withdraw('chi', true));
    await assertSucceeds(withdraw('chi'));
    await assertFails(deleteDoc(ref('an', 'groups', 'g1', 'claims', 'chi_a1')));
    await assertSucceeds(deleteDoc(ref('chi', 'groups', 'g1', 'claims', 'chi_a1')));
  });

  test('membership list and group code are yours and the group\'s', async () => {
    await assertFails(setDoc(ref('dung', 'groupMemberships', 'dung', 'items', 'g1'), {}));
    await assertFails(getDoc(ref('binh', 'groupMemberships', 'chi', 'items', 'g1')));
    await assertFails(setDoc(ref('chi', 'groups', 'g1', 'private', 'join'), { code: 'MINE123456' }));
    await assertSucceeds(setDoc(ref('an', 'groups', 'g1', 'private', 'join'), {
      code: 'NEWCODE123' }));
  });

  test('the last person closes the group', async () => {
    await seed((store) =>
      updateDoc(doc(store, 'groups', 'g1'), { memberCount: 1, adminUids: ['an'] }),
    );
    await assertFails(deleteDoc(ref('chi', 'groups', 'g1')));
    const store = db('an');
    const batch = writeBatch(store);
    batch.delete(doc(store, 'groups', 'g1', 'private', 'join'));
    batch.delete(doc(store, 'groups', 'g1', 'members', 'an'));
    batch.delete(doc(store, 'groups', 'g1'));
    await assertSucceeds(batch.commit());
  });
});
