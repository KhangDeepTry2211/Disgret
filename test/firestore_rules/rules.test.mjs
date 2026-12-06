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
