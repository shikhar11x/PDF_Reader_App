import { useState } from 'react'
import { Link, useParams } from 'react-router-dom'
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { ArrowLeft } from 'lucide-react'
import {
  getHistory,
  getUser,
  grantSubscription,
  revokeSubscription,
  setBlocked,
} from '../lib/api'
import { PLANS, fmtDate, isActive, type UserProfile } from '../lib/types'
import StatusBadge from '../components/StatusBadge'

export default function UserDetailPage() {
  const { uid = '' } = useParams()
  const qc = useQueryClient()
  const [plan, setPlan] = useState(PLANS[0].label)
  const [error, setError] = useState('')

  const user = useQuery({ queryKey: ['user', uid], queryFn: () => getUser(uid) })
  const history = useQuery({ queryKey: ['history', uid], queryFn: () => getHistory(uid) })

  const refresh = () => {
    qc.invalidateQueries({ queryKey: ['user', uid] })
    qc.invalidateQueries({ queryKey: ['history', uid] })
    qc.invalidateQueries({ queryKey: ['users'] })
    qc.invalidateQueries({ queryKey: ['stats'] })
    qc.invalidateQueries({ queryKey: ['activity'] })
  }

  const run = useMutation({
    mutationFn: (fn: () => Promise<void>) => fn(),
    onSuccess: () => {
      setError('')
      refresh()
    },
    onError: (e) => setError((e as Error).message),
  })

  if (user.isLoading) return <p className="text-muted">Loading...</p>
  const u: UserProfile | null | undefined = user.data
  if (!u) return <p className="text-muted">User not found.</p>

  const active = isActive(u.subscription)
  const days = PLANS.find((p) => p.label === plan)!.days

  return (
    <div className="max-w-3xl">
      <Link to="/users" className="mb-4 inline-flex items-center gap-2 text-sm text-muted hover:text-white">
        <ArrowLeft size={16} /> Back to users
      </Link>

      <h1 className="text-2xl font-bold">{u.displayName || 'No name'}</h1>
      <p className="mb-6 text-muted">{u.email}</p>

      {error && (
        <p className="mb-4 rounded-lg bg-danger/10 px-4 py-3 text-sm text-danger">{error}</p>
      )}

      <div className="mb-6 rounded-2xl border border-line bg-navy-800 p-6">
        <div className="mb-4 flex items-center justify-between">
          <h2 className="font-semibold">Subscription</h2>
          <StatusBadge sub={u.subscription} />
        </div>
        <p className="text-sm text-muted">
          Plan: {u.subscription.planId ?? '-'} · Valid until {fmtDate(u.subscription.endAt)}
        </p>

        <div className="mt-5 flex flex-wrap items-center gap-3">
          <select
            value={plan}
            onChange={(e) => setPlan(e.target.value)}
            className="rounded-xl border border-line bg-navy-900 px-4 py-2.5 outline-none focus:border-accent"
          >
            {PLANS.map((p) => (
              <option key={p.label} value={p.label}>
                {p.label} ({p.days} days)
              </option>
            ))}
          </select>
          <button
            disabled={run.isPending}
            onClick={() => run.mutate(() => grantSubscription(u, plan, days))}
            className="rounded-xl bg-accent px-5 py-2.5 font-semibold hover:opacity-90 disabled:opacity-50"
          >
            {active ? 'Extend subscription' : 'Activate subscription'}
          </button>
          {active && (
            <button
              disabled={run.isPending}
              onClick={() => {
                if (window.confirm('Deactivate this subscription? The user loses paid access immediately.')) {
                  run.mutate(() => revokeSubscription(u))
                }
              }}
              className="rounded-xl border border-line px-5 py-2.5 text-muted hover:bg-navy-700 disabled:opacity-50"
            >
              Deactivate
            </button>
          )}
        </div>
      </div>

      <div className="mb-6 flex items-center justify-between rounded-2xl border border-line bg-navy-800 p-6">
        <div>
          <h2 className="font-semibold">Block access</h2>
          <p className="text-sm text-muted">Blocked users cannot open reports.</p>
        </div>
        <button
          disabled={run.isPending}
          onClick={() => run.mutate(() => setBlocked(u, !u.accessBlocked))}
          className={`rounded-xl px-5 py-2.5 font-semibold disabled:opacity-50 ${
            u.accessBlocked ? 'bg-success/20 text-success' : 'bg-danger/20 text-danger'
          }`}
        >
          {u.accessBlocked ? 'Unblock user' : 'Block user'}
        </button>
      </div>

      <h2 className="mb-3 text-lg font-semibold">Subscription history</h2>
      <div className="rounded-2xl border border-line bg-navy-800">
        {history.data?.length === 0 && (
          <p className="p-5 text-sm text-muted">No subscription history.</p>
        )}
        {history.data?.map((h) => (
          <div key={h.id} className="flex items-center justify-between border-b border-line px-5 py-3 last:border-b-0">
            <div>
              <p className="text-sm font-medium">{h.planId}</p>
              <p className="text-xs text-muted">
                {fmtDate(h.startAt)} → {fmtDate(h.endAt)}
              </p>
            </div>
            <span className={`text-xs font-semibold ${h.status === 'active' ? 'text-success' : 'text-danger'}`}>
              {h.status}
            </span>
          </div>
        ))}
      </div>
    </div>
  )
}