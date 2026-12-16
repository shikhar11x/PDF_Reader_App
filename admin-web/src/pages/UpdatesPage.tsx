import { useState, type FormEvent } from 'react'
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { Plus, Search } from 'lucide-react'
import {
  deleteUpdate,
  listUpdates,
  saveUpdate,
  setUpdatePublished,
} from '../lib/api'
import { UPDATE_TYPES, fmtDate, type AppUpdate, type UpdateType } from '../lib/types'
import Modal, { inputCls } from '../components/Modal'
import Pager from '../components/Pager'

const PAGE_SIZE = 10

const typeStyle: Record<UpdateType, string> = {
  update: 'bg-accent/15 text-accent',
  announcement: 'bg-accent-soft/15 text-accent-soft',
  important: 'bg-danger/15 text-danger',
}

function UpdateForm({
  existing,
  onClose,
  onSaved,
}: {
  existing: AppUpdate | null
  onClose: () => void
  onSaved: () => void
}) {
  const [title, setTitle] = useState(existing?.title ?? '')
  const [body, setBody] = useState(existing?.body ?? '')
  const [type, setType] = useState<UpdateType>(existing?.type ?? 'update')
  const [publish, setPublish] = useState(existing?.published ?? true)
  const [error, setError] = useState('')
  const [busy, setBusy] = useState(false)

  const submit = async (e: FormEvent) => {
    e.preventDefault()
    if (title.trim().length < 3) {
      setError('Title needs at least 3 characters.')
      return
    }
    if (!body.trim()) {
      setError('Write something for the post.')
      return
    }
    setBusy(true)
    try {
      await saveUpdate(existing, { title, body, type, publish })
      onSaved()
    } catch (err) {
      setError((err as Error).message)
      setBusy(false)
    }
  }

  return (
    <Modal title={existing ? 'Edit post' : 'New post'} onClose={onClose}>
      <form onSubmit={submit} className="space-y-4">
        <div>
          <label className="mb-1 block text-sm text-muted">Title</label>
          <input className={inputCls} value={title} onChange={(e) => setTitle(e.target.value)} />
        </div>
        <div>
          <label className="mb-1 block text-sm text-muted">Description</label>
          <textarea className={inputCls} rows={7} value={body} onChange={(e) => setBody(e.target.value)} />
        </div>
        <div>
          <label className="mb-1 block text-sm text-muted">Type</label>
          <select className={inputCls} value={type} onChange={(e) => setType(e.target.value as UpdateType)}>
            {UPDATE_TYPES.map((t) => (
              <option key={t.value} value={t.value}>{t.label}</option>
            ))}
          </select>
        </div>
        <label className="flex items-center gap-3 text-sm">
          <input type="checkbox" checked={publish} onChange={(e) => setPublish(e.target.checked)} />
          Publish (visible to users)
        </label>
        <p className="text-xs text-muted">Image upload and push notifications will be added with the paid backend.</p>

        {error && <p className="rounded-lg bg-danger/10 px-3 py-2 text-sm text-danger">{error}</p>}

        <div className="flex justify-end gap-3 pt-2">
          <button type="button" onClick={onClose} className="rounded-xl border border-line px-5 py-2.5 text-muted hover:bg-navy-700">
            Cancel
          </button>
          <button disabled={busy} className="rounded-xl bg-accent px-5 py-2.5 font-semibold hover:opacity-90 disabled:opacity-50">
            {busy ? 'Saving...' : existing ? 'Save changes' : 'Create post'}
          </button>
        </div>
      </form>
    </Modal>
  )
}

export default function UpdatesPage() {
  const qc = useQueryClient()
  const updates = useQuery({ queryKey: ['updates'], queryFn: listUpdates })

  const [search, setSearch] = useState('')
  const [page, setPage] = useState(1)
  const [form, setForm] = useState<{ open: boolean; existing: AppUpdate | null }>({
    open: false,
    existing: null,
  })
  const [error, setError] = useState('')

  const refresh = () => {
    ;['updates', 'activity', 'activityLog'].forEach((k) =>
      qc.invalidateQueries({ queryKey: [k] }),
    )
  }

  const act = useMutation({
    mutationFn: (fn: () => Promise<void>) => fn(),
    onSuccess: () => {
      setError('')
      refresh()
    },
    onError: (e) => setError((e as Error).message),
  })

  const filtered = (updates.data ?? []).filter((u) =>
    u.title.toLowerCase().includes(search.trim().toLowerCase()),
  )
  const pages = Math.max(1, Math.ceil(filtered.length / PAGE_SIZE))
  const current = Math.min(page, pages)
  const rows = filtered.slice((current - 1) * PAGE_SIZE, current * PAGE_SIZE)

  return (
    <div>
      <div className="mb-6 flex items-center justify-between">
        <h1 className="text-2xl font-bold">Updates</h1>
        <button
          onClick={() => setForm({ open: true, existing: null })}
          className="flex items-center gap-2 rounded-xl bg-accent px-4 py-2.5 font-semibold hover:opacity-90"
        >
          <Plus size={18} /> New post
        </button>
      </div>

      <div className="relative mb-4 max-w-md">
        <Search size={18} className="absolute left-4 top-1/2 -translate-y-1/2 text-muted" />
        <input
          value={search}
          onChange={(e) => {
            setSearch(e.target.value)
            setPage(1)
          }}
          placeholder="Search by title"
          className="w-full rounded-xl border border-line bg-navy-800 py-2.5 pl-11 pr-4 outline-none focus:border-accent"
        />
      </div>

      {(error || updates.isError) && (
        <p className="mb-4 rounded-lg bg-danger/10 px-4 py-3 text-sm text-danger">
          {error || (updates.error as Error).message}
        </p>
      )}

      <div className="overflow-x-auto rounded-2xl border border-line bg-navy-800">
        <table className="w-full min-w-[700px] text-left text-sm">
          <thead className="border-b border-line text-muted">
            <tr>
              <th className="px-5 py-3 font-medium">Title</th>
              <th className="px-5 py-3 font-medium">Type</th>
              <th className="px-5 py-3 font-medium">Status</th>
              <th className="px-5 py-3 font-medium">Created</th>
              <th className="px-5 py-3 text-right font-medium">Actions</th>
            </tr>
          </thead>
          <tbody>
            {updates.isLoading && (
              <tr><td colSpan={5} className="px-5 py-6 text-muted">Loading...</td></tr>
            )}
            {!updates.isLoading && rows.length === 0 && (
              <tr><td colSpan={5} className="px-5 py-6 text-muted">No posts found.</td></tr>
            )}
            {rows.map((u) => (
              <tr key={u.id} className="border-b border-line last:border-b-0">
                <td className="max-w-xs px-5 py-3">
                  <p className="truncate font-medium">{u.title}</p>
                </td>
                <td className="px-5 py-3">
                  <span className={`rounded-full px-3 py-1 text-xs font-semibold ${typeStyle[u.type]}`}>
                    {UPDATE_TYPES.find((t) => t.value === u.type)?.label}
                  </span>
                </td>
                <td className="px-5 py-3">
                  <span
                    className={`rounded-full px-3 py-1 text-xs font-semibold ${
                      u.published ? 'bg-success/15 text-success' : 'bg-warning/15 text-warning'
                    }`}
                  >
                    {u.published ? 'Published' : 'Draft'}
                  </span>
                </td>
                <td className="px-5 py-3 text-muted">{fmtDate(u.createdAt)}</td>
                <td className="px-5 py-3">
                  <div className="flex justify-end gap-2 text-xs">
                    <button
                      onClick={() => setForm({ open: true, existing: u })}
                      className="rounded-lg border border-line px-3 py-1.5 text-muted hover:bg-navy-700"
                    >
                      Edit
                    </button>
                    <button
                      disabled={act.isPending}
                      onClick={() => act.mutate(() => setUpdatePublished(u, !u.published))}
                      className="rounded-lg border border-line px-3 py-1.5 text-muted hover:bg-navy-700 disabled:opacity-50"
                    >
                      {u.published ? 'Unpublish' : 'Publish'}
                    </button>
                    <button
                      disabled={act.isPending}
                      onClick={() => {
                        if (window.confirm(`Delete "${u.title}" permanently?`)) {
                          act.mutate(() => deleteUpdate(u))
                        }
                      }}
                      className="rounded-lg border border-danger/40 px-3 py-1.5 text-danger hover:bg-danger/10 disabled:opacity-50"
                    >
                      Delete
                    </button>
                  </div>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>

      <Pager page={current} pages={pages} onChange={setPage} />

      {form.open && (
        <UpdateForm
          existing={form.existing}
          onClose={() => setForm({ open: false, existing: null })}
          onSaved={() => {
            setForm({ open: false, existing: null })
            refresh()
          }}
        />
      )}
    </div>
  )
}