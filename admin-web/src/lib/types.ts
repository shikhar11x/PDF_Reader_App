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