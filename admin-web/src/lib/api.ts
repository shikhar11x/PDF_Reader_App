import {
  Bytes,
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
  startAfter,
  startAt,
  Timestamp,
  updateDoc,
  where,
  writeBatch,
  type QueryDocumentSnapshot,
  type WriteBatch,
} from 'firebase/firestore'
import { auth, db } from './firebase'
import {
  isActive,
  parseReport,
  parseUpdate,
  parseUser,
  toDate,
  type ActivityItem,
  type AppUpdate,
  type HistoryItem,
  type Report,
  type UpdateType,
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
      count(query(collection(db, 'reports'), where('status', '==', 'published'))),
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

// ---------- Shared log helper ----------
function logTo(
  batch: WriteBatch,
  action: string,
  targetType: string,
  targetId: string,
) {
  const admin = currentAdmin()
  batch.set(doc(collection(db, 'activityLogs')), {
    actorId: admin.uid,
    actorEmail: admin.email ?? '',
    action,
    targetType,
    targetId,
    createdAt: serverTimestamp(),
  })
}

// ---------- Reports ----------
export interface ReportInput {
  title: string
  description: string
  category: string
  access: 'free' | 'paid'
  publish: boolean
}

export async function listReports(): Promise<Report[]> {
  const snap = await getDocs(
    query(collection(db, 'reports'), orderBy('createdAt', 'desc')),
  )
  return snap.docs.map((d) => parseReport(d.id, d.data()))
}

export async function saveReport(existing: Report | null, input: ReportInput) {
  const admin = currentAdmin()
  const batch = writeBatch(db)
  const ref = existing
    ? doc(db, 'reports', existing.id)
    : doc(collection(db, 'reports'))
  const title = input.title.trim()

  const data = {
    title,
    titleLower: title.toLowerCase(),
    description: input.description.trim(),
    categoryName: input.category,
    accessLevel: input.access,
    status: input.publish ? 'published' : 'draft',
    updatedAt: serverTimestamp(),
  }

  if (!existing) {
    batch.set(ref, {
      ...data,
      filePath: null,
      thumbnailPath: null,
      publishedAt: input.publish ? serverTimestamp() : null,
      createdBy: admin.uid,
      createdAt: serverTimestamp(),
    })
    logTo(batch, `Created report "${title}"`, 'report', ref.id)
  } else {
    batch.update(ref, {
      ...data,
      ...(input.publish && !existing.publishedAt
        ? { publishedAt: serverTimestamp() }
        : {}),
    })
    logTo(batch, `Edited report "${title}"`, 'report', ref.id)
  }
  await batch.commit()
}

export async function setReportPublished(r: Report, publish: boolean) {
  const batch = writeBatch(db)
  batch.update(doc(db, 'reports', r.id), {
    status: publish ? 'published' : 'draft',
    updatedAt: serverTimestamp(),
    ...(publish && !r.publishedAt ? { publishedAt: serverTimestamp() } : {}),
  })
  logTo(
    batch,
    `${publish ? 'Published' : 'Unpublished'} report "${r.title}"`,
    'report',
    r.id,
  )
  await batch.commit()
}

export async function deleteReport(r: Report) {
  await deleteChunks(r.id)
  const batch = writeBatch(db)
  batch.delete(doc(db, 'reports', r.id))
  logTo(batch, `Deleted report "${r.title}"`, 'report', r.id)
  await batch.commit()
}

// ---------- Updates ----------
export interface UpdateInput {
  title: string
  body: string
  type: UpdateType
  publish: boolean
}

export async function listUpdates(): Promise<AppUpdate[]> {
  const snap = await getDocs(
    query(collection(db, 'updates'), orderBy('createdAt', 'desc')),
  )
  return snap.docs.map((d) => parseUpdate(d.id, d.data()))
}

export async function saveUpdate(existing: AppUpdate | null, input: UpdateInput) {
  const admin = currentAdmin()
  const batch = writeBatch(db)
  const ref = existing
    ? doc(db, 'updates', existing.id)
    : doc(collection(db, 'updates'))
  const title = input.title.trim()

  const data = {
    title,
    titleLower: title.toLowerCase(),
    body: input.body.trim(),
    type: input.type,
    status: input.publish ? 'published' : 'draft',
    updatedAt: serverTimestamp(),
  }

  if (!existing) {
    batch.set(ref, {
      ...data,
      imagePath: null,
      pushSent: false,
      publishedAt: input.publish ? serverTimestamp() : null,
      createdBy: admin.uid,
      createdAt: serverTimestamp(),
    })
    logTo(batch, `Created post "${title}"`, 'update', ref.id)
  } else {
    batch.update(ref, {
      ...data,
      ...(input.publish && !existing.publishedAt
        ? { publishedAt: serverTimestamp() }
        : {}),
    })
    logTo(batch, `Edited post "${title}"`, 'update', ref.id)
  }
  await batch.commit()
}

export async function setUpdatePublished(u: AppUpdate, publish: boolean) {
  const batch = writeBatch(db)
  batch.update(doc(db, 'updates', u.id), {
    status: publish ? 'published' : 'draft',
    updatedAt: serverTimestamp(),
    ...(publish && !u.publishedAt ? { publishedAt: serverTimestamp() } : {}),
  })
  logTo(
    batch,
    `${publish ? 'Published' : 'Unpublished'} post "${u.title}"`,
    'update',
    u.id,
  )
  await batch.commit()
}

export async function deleteUpdate(u: AppUpdate) {
  const batch = writeBatch(db)
  batch.delete(doc(db, 'updates', u.id))
  logTo(batch, `Deleted post "${u.title}"`, 'update', u.id)
  await batch.commit()
}

// ---------- Activity log (cursor pagination) ----------
export interface ActivityPage {
  items: ActivityItem[]
  cursor: QueryDocumentSnapshot | null
}

export async function fetchActivityPage(
  cursor: QueryDocumentSnapshot | null,
  size = 20,
): Promise<ActivityPage> {
  const col = collection(db, 'activityLogs')
  const q = cursor
    ? query(col, orderBy('createdAt', 'desc'), startAfter(cursor), limit(size))
    : query(col, orderBy('createdAt', 'desc'), limit(size))

  const snap = await getDocs(q)
  return {
    items: snap.docs.map((d) => ({
      id: d.id,
      action: d.data().action ?? '',
      actorEmail: d.data().actorEmail ?? '',
      createdAt: toDate(d.data().createdAt),
    })),
    cursor: snap.docs.length === size ? snap.docs[snap.docs.length - 1] : null,
  }
}

// ---------- PDF storage (Firestore chunks) ----------
const CHUNK_SIZE = 700_000
export const MAX_PDF_BYTES = 10 * 1024 * 1024

async function deleteChunks(reportId: string) {
  const snap = await getDocs(collection(db, 'reports', reportId, 'chunks'))
  for (let i = 0; i < snap.docs.length; i += 400) {
    const batch = writeBatch(db)
    snap.docs.slice(i, i + 400).forEach((d) => batch.delete(d.ref))
    await batch.commit()
  }
}

export async function uploadReportPdf(
  r: Report,
  file: File,
  onProgress: (done: number, total: number) => void,
) {
  if (file.size === 0 || file.size > MAX_PDF_BYTES) {
    throw new Error('PDF must be between 1 byte and 10 MB.')
  }
  const head = await file.slice(0, 5).text()
  if (head !== '%PDF-') throw new Error('That file is not a valid PDF.')

  const reportRef = doc(db, 'reports', r.id)

  // Mark as "no file" first, so a half-finished upload is never served.
  await updateDoc(reportRef, { filePath: null })
  await deleteChunks(r.id)

  const bytes = new Uint8Array(await file.arrayBuffer())
  const total = Math.ceil(bytes.length / CHUNK_SIZE)

  for (let start = 0; start < total; start += 4) {
    const batch = writeBatch(db)
    for (let i = start; i < Math.min(start + 4, total); i++) {
      batch.set(doc(db, 'reports', r.id, 'chunks', String(i).padStart(4, '0')), {
        index: i,
        data: Bytes.fromUint8Array(
          bytes.slice(i * CHUNK_SIZE, (i + 1) * CHUNK_SIZE),
        ),
      })
    }
    await batch.commit()
    onProgress(Math.min(start + 4, total), total)
  }

  const batch = writeBatch(db)
  batch.update(reportRef, {
    filePath: 'firestore-chunks',
    fileSizeBytes: bytes.length,
    chunkCount: total,
    updatedAt: serverTimestamp(),
  })
  logTo(batch, `Uploaded PDF for "${r.title}"`, 'report', r.id)
  await batch.commit()
}

export async function removeReportPdf(r: Report) {
  await updateDoc(doc(db, 'reports', r.id), { filePath: null })
  await deleteChunks(r.id)
  const batch = writeBatch(db)
  batch.update(doc(db, 'reports', r.id), {
    fileSizeBytes: null,
    chunkCount: null,
    updatedAt: serverTimestamp(),
  })
  logTo(batch, `Removed PDF from "${r.title}"`, 'report', r.id)
  await batch.commit()
}