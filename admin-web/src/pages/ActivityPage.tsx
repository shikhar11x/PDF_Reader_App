import { useState } from 'react'
import { useInfiniteQuery } from '@tanstack/react-query'
import { Search } from 'lucide-react'
import type { QueryDocumentSnapshot } from 'firebase/firestore'
import { fetchActivityPage } from '../lib/api'
import { fmtDateTime } from '../lib/types'

export default function ActivityPage() {
  const [search, setSearch] = useState('')

  const log = useInfiniteQuery({
    queryKey: ['activityLog'],
    queryFn: ({ pageParam }) => fetchActivityPage(pageParam),
    initialPageParam: null as QueryDocumentSnapshot | null,
    getNextPageParam: (last) => last.cursor,
  })

  const q = search.trim().toLowerCase()
  const items = (log.data?.pages ?? [])
    .flatMap((p) => p.items)
    .filter(
      (a) =>
        !q ||
        a.action.toLowerCase().includes(q) ||
        a.actorEmail.toLowerCase().includes(q),
    )

  return (
    <div>
      <h1 className="mb-6 text-2xl font-bold">Activity logs</h1>

      <div className="relative mb-4 max-w-md">
        <Search size={18} className="absolute left-4 top-1/2 -translate-y-1/2 text-muted" />
        <input
          value={search}
          onChange={(e) => setSearch(e.target.value)}
          placeholder="Search loaded activity"
          className="w-full rounded-xl border border-line bg-navy-800 py-2.5 pl-11 pr-4 outline-none focus:border-accent"
        />
      </div>

      {log.isError && (
        <p className="mb-4 rounded-lg bg-danger/10 px-4 py-3 text-sm text-danger">
          {(log.error as Error).message}
        </p>
      )}

      <div className="rounded-2xl border border-line bg-navy-800">
        {log.isLoading && <p className="p-5 text-sm text-muted">Loading...</p>}
        {!log.isLoading && items.length === 0 && (
          <p className="p-5 text-sm text-muted">No activity found.</p>
        )}
        {items.map((a) => (
          <div
            key={a.id}
            className="flex items-center justify-between gap-4 border-b border-line px-5 py-3 last:border-b-0"
          >
            <div className="min-w-0">
              <p className="truncate text-sm">{a.action}</p>
              <p className="truncate text-xs text-muted">{a.actorEmail}</p>
            </div>
            <span className="shrink-0 text-xs text-muted">{fmtDateTime(a.createdAt)}</span>
          </div>
        ))}
      </div>

      {log.hasNextPage && (
        <div className="mt-4 flex justify-center">
          <button
            onClick={() => log.fetchNextPage()}
            disabled={log.isFetchingNextPage}
            className="rounded-xl border border-line px-5 py-2.5 text-sm text-muted hover:bg-navy-700 disabled:opacity-50"
          >
            {log.isFetchingNextPage ? 'Loading...' : 'Load more'}
          </button>
        </div>
      )}
    </div>
  )
}