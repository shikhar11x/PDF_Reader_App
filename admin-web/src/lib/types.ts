import type { DocumentData, Timestamp } from 'firebase/firestore'

export type SubStatus = 'none' | 'active' | 'expired' | 'cancelled'

export interface Subscription {
  status: SubStatus
  planId: string | null
  startAt: Date | null
  endAt: Date | null
}

export interface UserProfile {
  uid: string
  email: string
  displayName: string
  subscription: Subscription
  accessBlocked: boolean
  createdAt: Date | null
}

export interface HistoryItem {
  id: string
  planId: string
  status: string
  startAt: Date | null
  endAt: Date | null
  createdAt: Date | null
}

export interface ActivityItem {
  id: string
  action: string
  actorEmail: string
  createdAt: Date | null
}

export const PLANS = [
  { label: '1 month', days: 30 },
  { label: '3 months', days: 90 },
  { label: '6 months', days: 180 },
  { label: '1 year', days: 365 },
]

export function toDate(v: unknown): Date | null {
  const t = v as Timestamp | null | undefined
  return t && typeof t.toDate === 'function' ? t.toDate() : null
}

export function parseUser(uid: string, d: DocumentData): UserProfile {
  const s = (d.subscription ?? {}) as DocumentData
  const raw = (s.status as string) ?? 'none'
  const status: SubStatus = ['active', 'expired', 'cancelled'].includes(raw)
    ? (raw as SubStatus)
    : 'none'

  return {
    uid,
    email: d.email ?? '',
    displayName: d.displayName ?? '',
    accessBlocked: d.accessBlocked ?? false,
    createdAt: toDate(d.createdAt),
    subscription: {
      status,
      planId: s.planId ?? null,
      startAt: toDate(s.startAt),
      endAt: toDate(s.endAt),
    },
  }
}

/** "active" with a missing or past end date counts as expired. */
export function effectiveStatus(s: Subscription): SubStatus {
  if (s.status === 'active') {
    if (!s.endAt || s.endAt.getTime() <= Date.now()) return 'expired'
  }
  return s.status
}

export const isActive = (s: Subscription) => effectiveStatus(s) === 'active'

export const fmtDate = (d: Date | null) =>
  d
    ? d.toLocaleDateString('en-IN', {
        day: 'numeric',
        month: 'short',
        year: 'numeric',
      })
    : '-'

export const fmtDateTime = (d: Date | null) =>
  d
    ? d.toLocaleString('en-IN', {
        day: 'numeric',
        month: 'short',
        hour: 'numeric',
        minute: '2-digit',
      })
    : ''

// ---------- Reports ----------
export const REPORT_CATEGORIES = ['Market', 'Economy', 'Company', 'Sector', 'Other']

export interface Report {
  id: string
  title: string
  description: string
  category: string
  access: 'free' | 'paid'
  published: boolean
  hasFile: boolean
  createdAt: Date | null
  publishedAt: Date | null
}

export function parseReport(id: string, d: DocumentData): Report {
  return {
    id,
    title: d.title ?? '',
    description: d.description ?? '',
    category: d.categoryName ?? 'Other',
    access: d.accessLevel === 'free' ? 'free' : 'paid',
    published: d.status === 'published',
    hasFile: !!d.filePath,
    createdAt: toDate(d.createdAt),
    publishedAt: toDate(d.publishedAt),
  }
}

// ---------- Updates ----------
export type UpdateType = 'update' | 'announcement' | 'important'
export const UPDATE_TYPES: { value: UpdateType; label: string }[] = [
  { value: 'update', label: 'Update' },
  { value: 'announcement', label: 'Announcement' },
  { value: 'important', label: 'Important' },
]

export interface AppUpdate {
  id: string
  title: string
  body: string
  type: UpdateType
  published: boolean
  createdAt: Date | null
  publishedAt: Date | null
}

export function parseUpdate(id: string, d: DocumentData): AppUpdate {
  const t = d.type as string
  return {
    id,
    title: d.title ?? '',
    body: d.body ?? '',
    type: t === 'announcement' || t === 'important' ? t : 'update',
    published: d.status === 'published',
    createdAt: toDate(d.createdAt),
    publishedAt: toDate(d.publishedAt),
  }
}

