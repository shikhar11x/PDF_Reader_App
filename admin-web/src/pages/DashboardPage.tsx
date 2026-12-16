import { useQuery } from '@tanstack/react-query'
import { RefreshCw, Users, BadgeCheck, Clock, FileText } from 'lucide-react'
import { fetchActivity, fetchStats } from '../lib/api'
import { fmtDateTime } from '../lib/types'

function StatCard({
  label,
  value,
  icon: Icon,
  color,
}: {
  label: string
  value: number | undefined
  icon: typeof Users
  color: string
}) {
  return (
    <div className="rounded-2xl border border-line bg-navy-800 p-5">
      <div className={`mb-4 flex h-10 w-10 items-center justify-center rounded-xl ${color}`}>
        <Icon size={20} />
      </div>
      <p className="text-3xl font-bold">{value ?? '-'}</p>
      <p className="mt-1 text-sm text-muted">{label}</p>
    </div>
  )
}

export default function DashboardPage() {
  const stats = useQuery({ queryKey: ['stats'], queryFn: fetchStats })
  const activity = useQuery({ queryKey: ['activity'], queryFn: () => fetchActivity(8) })

  const refresh = () => {
    stats.refetch()
    activity.refetch()
  }

  return (
    <div>
      <div className="mb-6 flex items-center justify-between">
        <h1 className="text-2xl font-bold">Dashboard</h1>
        <button
          onClick={refresh}
          className="flex items-center gap-2 rounded-xl border border-line px-4 py-2 text-sm text-muted hover:bg-navy-700"
        >
          <RefreshCw size={15} className={stats.isFetching ? 'animate-spin' : ''} />
          Refresh
        </button>
      </div>

      {stats.isError && (
        <p className="mb-4 rounded-lg bg-danger/10 px-4 py-3 text-sm text-danger">
          Could not load stats: {(stats.error as Error).message}
        </p>
      )}

      <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 xl:grid-cols-4">
        <StatCard label="Total users" value={stats.data?.totalUsers} icon={Users} color="bg-accent/15 text-accent" />
        <StatCard label="Active paid users" value={stats.data?.activeUsers} icon={BadgeCheck} color="bg-success/15 text-success" />
        <StatCard label="Expired subscriptions" value={stats.data?.expiredUsers} icon={Clock} color="bg-warning/15 text-warning" />
        <StatCard label="Published reports" value={stats.data?.totalReports} icon={FileText} color="bg-accent-soft/15 text-accent-soft" />
      </div>

      <h2 className="mb-3 mt-10 text-lg font-semibold">Recent activity</h2>
      <div className="rounded-2xl border border-line bg-navy-800">
        {activity.isLoading && <p className="p-5 text-sm text-muted">Loading...</p>}
        {activity.data?.length === 0 && (
          <p className="p-5 text-sm text-muted">No activity yet.</p>
        )}
        {activity.data?.map((a) => (
          <div
            key={a.id}
            className="flex items-center justify-between gap-4 border-b border-line px-5 py-3 last:border-b-0"
          >
            <div className="min-w-0">
              <p className="truncate text-sm">{a.action}</p>
              <p className="truncate text-xs text-muted">{a.actorEmail}</p>
            </div>
            <span className="shrink-0 text-xs text-muted">
              {fmtDateTime(a.createdAt)}
            </span>
          </div>
        ))}
      </div>
    </div>
  )
}