import { useEffect, useState } from 'react'
import { useQuery } from '@tanstack/react-query'
import { useNavigate } from 'react-router-dom'
import { Search, Ban } from 'lucide-react'
import { listUsers } from '../lib/api'
import { fmtDate } from '../lib/types'
import StatusBadge from '../components/StatusBadge'

export default function UsersPage() {
  const navigate = useNavigate()
  const [input, setInput] = useState('')
  const [search, setSearch] = useState('')

  // wait 300ms after typing stops
  useEffect(() => {
    const t = setTimeout(() => setSearch(input), 300)
    return () => clearTimeout(t)
  }, [input])

  const users = useQuery({
    queryKey: ['users', search],
    queryFn: () => listUsers(search),
  })

  return (
    <div>
      <h1 className="mb-6 text-2xl font-bold">Users</h1>

      <div className="relative mb-4 max-w-md">
        <Search size={18} className="absolute left-4 top-1/2 -translate-y-1/2 text-muted" />
        <input
          value={input}
          onChange={(e) => setInput(e.target.value)}
          placeholder="Search by email"
          className="w-full rounded-xl border border-line bg-navy-800 py-3 pl-11 pr-4 outline-none focus:border-accent"
        />
      </div>

      {users.isError && (
        <p className="mb-4 rounded-lg bg-danger/10 px-4 py-3 text-sm text-danger">
          {(users.error as Error).message}
        </p>
      )}

      <div className="overflow-x-auto rounded-2xl border border-line bg-navy-800">
        <table className="w-full min-w-[640px] text-left text-sm">
          <thead className="border-b border-line text-muted">
            <tr>
              <th className="px-5 py-3 font-medium">User</th>
              <th className="px-5 py-3 font-medium">Status</th>
              <th className="px-5 py-3 font-medium">Valid until</th>
              <th className="px-5 py-3 font-medium">Joined</th>
            </tr>
          </thead>
          <tbody>
            {users.isLoading && (
              <tr><td colSpan={4} className="px-5 py-6 text-muted">Loading...</td></tr>
            )}
            {users.data?.length === 0 && (
              <tr><td colSpan={4} className="px-5 py-6 text-muted">No users found.</td></tr>
            )}
            {users.data?.map((u) => (
              <tr
                key={u.uid}
                onClick={() => navigate(`/users/${u.uid}`)}
                className="cursor-pointer border-b border-line last:border-b-0 hover:bg-navy-700"
              >
                <td className="px-5 py-3">
                  <div className="flex items-center gap-2">
                    <div>
                      <p className="font-medium">{u.displayName || u.email}</p>
                      {u.displayName && <p className="text-xs text-muted">{u.email}</p>}
                    </div>
                    {u.accessBlocked && <Ban size={15} className="text-danger" />}
                  </div>
                </td>
                <td className="px-5 py-3"><StatusBadge sub={u.subscription} /></td>
                <td className="px-5 py-3 text-muted">{fmtDate(u.subscription.endAt)}</td>
                <td className="px-5 py-3 text-muted">{fmtDate(u.createdAt)}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      <p className="mt-3 text-xs text-muted">Showing up to 50 users. Use search to narrow down.</p>
    </div>
  )
}