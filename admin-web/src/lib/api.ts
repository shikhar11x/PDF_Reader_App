import {
  collection,
  doc,
  endAt,
  getCountFromServer,
  getDoc,
  getDocs,
  limit,
  orderBy,
  query,
  serverTimestamp,
  startAt,
  Timestamp,
  where,
  writeBatch,
} from 'firebase/firestore'
import { auth, db } from './firebase'
import {
  isActive,
  parseUser,
  toDate,
  type ActivityItem,
  type HistoryItem,
  type UserProfile,
} from './types'

// ---------- Stats ----------
export async function fetchStats() {
  const users = collection(db, 'users')
  const count = async (q: Parameters<typeof getCountFromServer>[0]) =>
    (await getCountFromServer(q)).data().count

  const [total, active, markedActive, markedExpired, reports, posts] =
    await Promise.all([
      count(users),
      count(
        query(
          users,
          where('subscription.status', '==', 'active'),
          where('subscription.endAt', '>', Timestamp.now()),
        ),
      ),
      count(query(users, where('subscription.status', '==', 'active'))),
      count(query(users, where('subscription.status', '==', 'expired'))),
      count(collection(db, 'reports')),
      count(collection(db, 'updates')),
    ])

  return {
    totalUsers: total,
    activeUsers: active,
    // marked active but past endAt also counts as expired
    expiredUsers: markedExpired + (markedActive - active),
    totalReports: reports,
    totalPosts: posts,
  }
}

export async function fetchActivity(max = 8): Promise<ActivityItem[]> {
  const snap = await getDocs(
    query(
      collection(db, 'activityLogs'),
      orderBy('createdAt', 'desc'),
      limit(max),
    ),
  )
  return snap.docs.map((d) => ({
    id: d.id,
    action: d.data().action ?? '',
    actorEmail: d.data().actorEmail ?? '',
    createdAt: toDate(d.data().createdAt),
  }))
}

// ---------- Users ----------
export async function listUsers(search: string): Promise<UserProfile[]> {
  const q = search.trim().toLowerCase()
  const users = collection(db, 'users')
  const snap = await getDocs(
    q
      ? query(
          users,
          orderBy('emailLower'),
          startAt(q),
          endAt(q + '\uf8ff'),
          limit(50),
        )
      : query(users, orderBy('createdAt', 'desc'), limit(50)),
  )
  return snap.docs.map((d) => parseUser(d.id, d.data()))
}

export async function getUser(uid: string): Promise<UserProfile | null> {
  const snap = await getDoc(doc(db, 'users', uid))
  return snap.exists() ? parseUser(snap.id, snap.data()) : null
}

export async function getHistory(uid: string): Promise<HistoryItem[]> {
  const snap = await getDocs(
    query(collection(db, 'subscriptions'), where('userId', '==', uid)),
  )
  const list = snap.docs.map((d) => ({
    id: d.id,
    planId: d.data().planId ?? '-',
    status: d.data().status ?? '',
    startAt: toDate(d.data().startAt),
    endAt: toDate(d.data().endAt),
    createdAt: toDate(d.data().createdAt),
  }))
  const t = (x: HistoryItem) => x.createdAt?.getTime() ?? 0
  return list.sort((a, b) => t(b) - t(a)).slice(0, 20)
}

function currentAdmin() {
  const a = auth.currentUser
  if (!a) throw new Error('Not signed in')
  return a
}

export async function grantSubscription(
  user: UserProfile,
  planLabel: string,
  days: number,
) {
  const admin = currentAdmin()
  const now = new Date()
  const currentEnd = user.subscription.endAt
  const start =
    isActive(user.subscription) && currentEnd ? currentEnd : now
  const end = new Date(start.getTime() + days * 86400000)

  const batch = writeBatch(db)
  batch.update(doc(db, 'users', user.uid), {
    subscription: {
      status: 'active',
      planId: planLabel,
      startAt: Timestamp.fromDate(now),
      endAt: Timestamp.fromDate(end),
    },
  })
  batch.set(doc(collection(db, 'subscriptions')), {
    userId: user.uid,
    planId: planLabel,
    status: 'active',
    startAt: Timestamp.fromDate(start),
    endAt: Timestamp.fromDate(end),
    source: 'manual',
    grantedBy: admin.uid,
    note: '',
    createdAt: serverTimestamp(),
  })
  batch.set(doc(collection(db, 'activityLogs')), {
    actorId: admin.uid,
    actorEmail: admin.email ?? '',
    action: `Activated ${planLabel} for ${user.email}`,
    targetType: 'user',
    targetId: user.uid,
    createdAt: serverTimestamp(),
  })
  await batch.commit()
}

export async function revokeSubscription(user: UserProfile) {
  const admin = currentAdmin()
  const now = Timestamp.now()
  const startAtTs = user.subscription.startAt
    ? Timestamp.fromDate(user.subscription.startAt)
    : null

  const batch = writeBatch(db)
  batch.update(doc(db, 'users', user.uid), {
    subscription: {
      status: 'cancelled',
      planId: user.subscription.planId,
      startAt: startAtTs,
      endAt: now,
    },
  })
  batch.set(doc(collection(db, 'subscriptions')), {
    userId: user.uid,
    planId: user.subscription.planId,
    status: 'cancelled',
    startAt: startAtTs,
    endAt: now,
    source: 'manual',
    grantedBy: admin.uid,
    note: 'Deactivated by admin',
    createdAt: serverTimestamp(),
  })
  batch.set(doc(collection(db, 'activityLogs')), {
    actorId: admin.uid,
    actorEmail: admin.email ?? '',
    action: `Deactivated subscription for ${user.email}`,
    targetType: 'user',
    targetId: user.uid,
    createdAt: serverTimestamp(),
  })
  await batch.commit()
}

export async function setBlocked(user: UserProfile, blocked: boolean) {
  const admin = currentAdmin()
  const batch = writeBatch(db)
  batch.update(doc(db, 'users', user.uid), { accessBlocked: blocked })
  batch.set(doc(collection(db, 'activityLogs')), {
    actorId: admin.uid,
    actorEmail: admin.email ?? '',
    action: `${blocked ? 'Blocked' : 'Unblocked'} access for ${user.email}`,
    targetType: 'user',
    targetId: user.uid,
    createdAt: serverTimestamp(),
  })
  await batch.commit()
}