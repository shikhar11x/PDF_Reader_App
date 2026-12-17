import { readFileSync } from 'node:fs'
import { afterAll, beforeAll, beforeEach, describe, it } from 'vitest'
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing'
import {
  doc, getDoc, getDocs, collection, setDoc, updateDoc, deleteDoc,
  serverTimestamp, Bytes,
} from 'firebase/firestore'


let env

beforeAll(async () => {
  env = await initializeTestEnvironment({
    projectId: 'rules-test',
    firestore: { rules: readFileSync('firestore.rules', 'utf8') },
  })
})
afterAll(() => env.cleanup())

beforeEach(async () => {
  await env.clearFirestore()
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore()
    await setDoc(doc(db, 'admins/admin1'), { createdAt: new Date() })
    await setDoc(doc(db, 'users/user1'), {
      email: 'u1@test.com', emailLower: 'u1@test.com', displayName: 'U1',
      photoUrl: null, accessBlocked: false,
      subscription: { status: 'none', planId: null, startAt: null, endAt: null },
      createdAt: new Date(), lastLoginAt: new Date(),
    })
    await setDoc(doc(db, 'reports/pub'), {
      title: 'Public report', status: 'published', accessLevel: 'paid',
    })
    await setDoc(doc(db, 'reports/draft'), {
      title: 'Draft report', status: 'draft', accessLevel: 'paid',
    })
    const future = new Date(Date.now() + 86400000)
    const base = {
      photoUrl: null, displayName: '', accessBlocked: false,
      createdAt: new Date(), lastLoginAt: new Date(),
    }
    await setDoc(doc(db, 'users/paid'), {
      ...base, email: 'p@test.com', emailLower: 'p@test.com',
      subscription: { status: 'active', planId: 'x', startAt: new Date(), endAt: future },
    })
    await setDoc(doc(db, 'users/blockedpaid'), {
      ...base, email: 'b@test.com', emailLower: 'b@test.com', accessBlocked: true,
      subscription: { status: 'active', planId: 'x', startAt: new Date(), endAt: future },
    })
    await setDoc(doc(db, 'users/lapsed'), {
      ...base, email: 'l@test.com', emailLower: 'l@test.com',
      subscription: { status: 'active', planId: 'x', startAt: new Date(), endAt: new Date(Date.now() - 1000) },
    })
    await setDoc(doc(db, 'reports/pub/chunks/0000'), {
      index: 0, data: Bytes.fromUint8Array(new Uint8Array([37, 80, 68, 70])),
    })
    await setDoc(doc(db, 'reports/draft/chunks/0000'), {
      index: 0, data: Bytes.fromUint8Array(new Uint8Array([37, 80, 68, 70])),
    })
    await setDoc(doc(db, 'reports/freepub'), {
      title: 'Free report', status: 'published', accessLevel: 'free',
    })
    await setDoc(doc(db, 'reports/freepub/chunks/0000'), {
      index: 0, data: Bytes.fromUint8Array(new Uint8Array([37, 80, 68, 70])),
    })
  })
})

const asUser = (uid, email) =>
  env.authenticatedContext(uid, { email }).firestore()
const asAdmin = () => asUser('admin1', 'admin@test.com')
const asUser1 = () => asUser('user1', 'u1@test.com')
const anon = () => env.unauthenticatedContext().firestore()

describe('admins collection', () => {
  it('user cannot make themselves admin', async () => {
    await assertFails(setDoc(doc(asUser1(), 'admins/user1'), { createdAt: new Date() }))
  })
  it('admin cannot write admins from client either', async () => {
    await assertFails(setDoc(doc(asAdmin(), 'admins/user1'), { createdAt: new Date() }))
  })
})

describe('users', () => {
  it('anonymous cannot read users', async () => {
    await assertFails(getDoc(doc(anon(), 'users/user1')))
  })
  it('user reads own doc but not others', async () => {
    await assertSucceeds(getDoc(doc(asUser1(), 'users/user1')))
    await assertFails(getDoc(doc(asUser('user2', 'u2@test.com'), 'users/user1')))
  })
  it('admin reads any user', async () => {
    await assertSucceeds(getDoc(doc(asAdmin(), 'users/user1')))
  })
  it('user cannot activate own subscription', async () => {
    await assertFails(updateDoc(doc(asUser1(), 'users/user1'), {
      subscription: { status: 'active', planId: 'x', startAt: null, endAt: null },
    }))
  })
  it('user cannot unblock themselves', async () => {
    await assertFails(updateDoc(doc(asUser1(), 'users/user1'), { accessBlocked: false, displayName: 'x', email: 'a@b.c' }))
  })
  it('user can edit own displayName', async () => {
    await assertSucceeds(updateDoc(doc(asUser1(), 'users/user1'), { displayName: 'New' }))
  })
  it('admin can update subscription', async () => {
    await assertSucceeds(updateDoc(doc(asAdmin(), 'users/user1'), {
      subscription: { status: 'active', planId: '1 month', startAt: new Date(), endAt: new Date() },
    }))
  })
  it('new user cannot register as already paid', async () => {
    await assertFails(setDoc(doc(asUser('user2', 'u2@test.com'), 'users/user2'), {
      email: 'u2@test.com', emailLower: 'u2@test.com', displayName: '', photoUrl: null,
      subscription: { status: 'active', planId: null, startAt: null, endAt: null },
      accessBlocked: false, createdAt: serverTimestamp(), lastLoginAt: serverTimestamp(),
    }))
  })
  it('new user can register as free', async () => {
    await assertSucceeds(setDoc(doc(asUser('user2', 'u2@test.com'), 'users/user2'), {
      email: 'u2@test.com', emailLower: 'u2@test.com', displayName: '', photoUrl: null,
      subscription: { status: 'none', planId: null, startAt: null, endAt: null },
      accessBlocked: false, createdAt: serverTimestamp(), lastLoginAt: serverTimestamp(),
    }))
  })
  it('nobody can delete users', async () => {
    await assertFails(deleteDoc(doc(asAdmin(), 'users/user1')))
  })
})

describe('reports', () => {
  it('user reads published report only', async () => {
    await assertSucceeds(getDoc(doc(asUser1(), 'reports/pub')))
    await assertFails(getDoc(doc(asUser1(), 'reports/draft')))
  })
  it('anonymous cannot read reports', async () => {
    await assertFails(getDoc(doc(anon(), 'reports/pub')))
  })
  it('user cannot create or delete reports', async () => {
    await assertFails(setDoc(doc(asUser1(), 'reports/new'), {
      title: 'Hacked', status: 'published', accessLevel: 'free',
    }))
    await assertFails(deleteDoc(doc(asUser1(), 'reports/pub')))
  })
  it('admin can create a valid report', async () => {
    await assertSucceeds(setDoc(doc(asAdmin(), 'reports/new'), {
      title: 'Valid report', status: 'draft', accessLevel: 'paid',
    }))
  })
  it('admin cannot save an invalid status', async () => {
    await assertFails(setDoc(doc(asAdmin(), 'reports/bad'), {
      title: 'Bad report', status: 'weird', accessLevel: 'paid',
    }))
  })
})

describe('subscriptions and logs', () => {
  it('user cannot write subscription history', async () => {
    await assertFails(setDoc(doc(asUser1(), 'subscriptions/s1'), { userId: 'user1' }))
  })
  it('user cannot read activity logs', async () => {
    await assertFails(getDoc(doc(asUser1(), 'activityLogs/l1')))
  })
  it('admin can write a log as themselves only', async () => {
    await assertSucceeds(setDoc(doc(asAdmin(), 'activityLogs/l1'), { actorId: 'admin1', action: 'x' }))
    await assertFails(setDoc(doc(asAdmin(), 'activityLogs/l2'), { actorId: 'someoneElse', action: 'x' }))
  })
})

describe('pdf chunks', () => {
  const chunks = (db, id) => getDocs(collection(db, `reports/${id}/chunks`))

  it('free user cannot read paid report chunks', async () => {
    await assertFails(chunks(asUser1(), 'pub'))
  })
  it('active subscriber can read paid report chunks', async () => {
    await assertSucceeds(chunks(asUser('paid', 'p@test.com'), 'pub'))
  })
  it('blocked subscriber cannot read chunks', async () => {
    await assertFails(chunks(asUser('blockedpaid', 'b@test.com'), 'pub'))
  })
  it('expired subscriber cannot read paid chunks', async () => {
    await assertFails(chunks(asUser('lapsed', 'l@test.com'), 'pub'))
  })
  it('free user can read free report chunks', async () => {
    await assertSucceeds(chunks(asUser1(), 'freepub'))
  })
  it('nobody but admin reads draft chunks', async () => {
    await assertFails(chunks(asUser('paid', 'p@test.com'), 'draft'))
    await assertSucceeds(chunks(asAdmin(), 'draft'))
  })
  it('anonymous cannot read chunks', async () => {
    await assertFails(chunks(anon(), 'freepub'))
  })
  it('user cannot write chunks, admin can', async () => {
    const data = Bytes.fromUint8Array(new Uint8Array([1, 2, 3]))
    await assertFails(setDoc(doc(asUser('paid', 'p@test.com'), 'reports/pub/chunks/0001'), { index: 1, data }))
    await assertSucceeds(setDoc(doc(asAdmin(), 'reports/pub/chunks/0001'), { index: 1, data }))
  })
})