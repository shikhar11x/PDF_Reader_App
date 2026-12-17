import { useRef, useState, type ChangeEvent, type FormEvent } from 'react'
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { Plus, Search } from 'lucide-react'
import {
  deleteReport,
  listReports,
  removeReportPdf,
  saveReport,
  setReportPublished,
  uploadReportPdf,
} from '../lib/api'
import { REPORT_CATEGORIES, fmtDate, type Report } from '../lib/types'
import Modal, { inputCls } from '../components/Modal'
import Pager from '../components/Pager'

const PAGE_SIZE = 10

function ReportForm({
  existing,
  onClose,
  onSaved,
}: {
  existing: Report | null
  onClose: () => void
  onSaved: () => void
}) {
  const [title, setTitle] = useState(existing?.title ?? '')
  const [description, setDescription] = useState(existing?.description ?? '')
  const [category, setCategory] = useState(
    REPORT_CATEGORIES.includes(existing?.category ?? '')
      ? existing!.category
      : REPORT_CATEGORIES[0],
  )
  const [access, setAccess] = useState<'free' | 'paid'>(existing?.access ?? 'paid')
  const [publish, setPublish] = useState(existing?.published ?? false)
  const [error, setError] = useState('')
  const [busy, setBusy] = useState(false)

  const submit = async (e: FormEvent) => {
    e.preventDefault()
    if (title.trim().length < 3) {
      setError('Title needs at least 3 characters.')
      return
    }
    setBusy(true)
    try {
      await saveReport(existing, { title, description, category, access, publish })
      onSaved()
    } catch (err) {
      setError((err as Error).message)
      setBusy(false)
    }
  }

  return (
    <Modal title={existing ? 'Edit report' : 'New report'} onClose={onClose}>
      <form onSubmit={submit} className="space-y-4">
        <div>
          <label className="mb-1 block text-sm text-muted">Title</label>
          <input className={inputCls} value={title} onChange={(e) => setTitle(e.target.value)} />
        </div>
        <div>
          <label className="mb-1 block text-sm text-muted">Description</label>
          <textarea
            className={inputCls}
            rows={5}
            value={description}
            onChange={(e) => setDescription(e.target.value)}
          />
        </div>
        <div className="grid grid-cols-2 gap-3">
          <div>
            <label className="mb-1 block text-sm text-muted">Category</label>
            <select className={inputCls} value={category} onChange={(e) => setCategory(e.target.value)}>
              {REPORT_CATEGORIES.map((c) => (
                <option key={c}>{c}</option>
              ))}
            </select>
          </div>
          <div>
            <label className="mb-1 block text-sm text-muted">Access</label>
            <select
              className={inputCls}
              value={access}
              onChange={(e) => setAccess(e.target.value as 'free' | 'paid')}
            >
              <option value="paid">Paid</option>
              <option value="free">Free</option>
            </select>
          </div>
        </div>
        <label className="flex items-center gap-3 text-sm">
          <input type="checkbox" checked={publish} onChange={(e) => setPublish(e.target.checked)} />
          Publish (visible to users)
        </label>
        <p className="text-xs text-muted">Upload a PDF from the report actions after saving.</p>

        {error && <p className="rounded-lg bg-danger/10 px-3 py-2 text-sm text-danger">{error}</p>}

        <div className="flex justify-end gap-3 pt-2">
          <button type="button" onClick={onClose} className="rounded-xl border border-line px-5 py-2.5 text-muted hover:bg-navy-700">
            Cancel
          </button>
          <button disabled={busy} className="rounded-xl bg-accent px-5 py-2.5 font-semibold hover:opacity-90 disabled:opacity-50">
            {busy ? 'Saving...' : existing ? 'Save changes' : 'Create report'}
          </button>
        </div>
      </form>
    </Modal>
  )
}

export default function ReportsPage() {
  const qc = useQueryClient()
  const reports = useQuery({ queryKey: ['reports'], queryFn: listReports })

  const [search, setSearch] = useState('')
  const [status, setStatus] = useState<'all' | 'published' | 'draft'>('all')
  const [page, setPage] = useState(1)
  const [form, setForm] = useState<{ open: boolean; existing: Report | null }>({
    open: false,
    existing: null,
  })
  const [error, setError] = useState('')
  const fileRef = useRef<HTMLInputElement>(null)
  const [target, setTarget] = useState<Report | null>(null)
  const [progress, setProgress] = useState('')

  const pickPdf = (r: Report) => {
    setTarget(r)
    fileRef.current?.click()
  }

  const onFile = async (e: ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0]
    e.target.value = ''
    if (!file || !target) return
    try {
      setError('')
      setProgress('Uploading...')
      await uploadReportPdf(target, file, (d, t) =>
        setProgress(`Uploading part ${d} of ${t}`),
      )
      refresh()
    } catch (err) {
      setError((err as Error).message)
    } finally {
      setProgress('')
      setTarget(null)
    }
  }

  const refresh = () => {
    ;['reports', 'stats', 'activity', 'activityLog'].forEach((k) =>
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

  const filtered = (reports.data ?? []).filter((r) => {
    const okStatus =
      status === 'all' || (status === 'published' ? r.published : !r.published)
    return okStatus && r.title.toLowerCase().includes(search.trim().toLowerCase())
  })
  const pages = Math.max(1, Math.ceil(filtered.length / PAGE_SIZE))
  const current = Math.min(page, pages)
  const rows = filtered.slice((current - 1) * PAGE_SIZE, current * PAGE_SIZE)

  return (
    <div>
      <div className="mb-6 flex items-center justify-between">
        <h1 className="text-2xl font-bold">Reports</h1>
        <button
          onClick={() => setForm({ open: true, existing: null })}
          className="flex items-center gap-2 rounded-xl bg-accent px-4 py-2.5 font-semibold hover:opacity-90"
        >
          <Plus size={18} /> New report
        </button>
      </div>

      <input
        ref={fileRef}
        type="file"
        accept="application/pdf"
        className="hidden"
        onChange={onFile}
      />
      {progress && (
        <p className="mb-4 rounded-lg bg-accent/10 px-4 py-3 text-sm text-accent-soft">
          {progress} for "{target?.title}". Do not close this page.
        </p>
      )}

      <div className="mb-4 flex flex-wrap gap-3">
        <div className="relative min-w-[220px] flex-1 sm:max-w-md">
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
        <select
          value={status}
          onChange={(e) => {
            setStatus(e.target.value as 'all' | 'published' | 'draft')
            setPage(1)
          }}
          className="rounded-xl border border-line bg-navy-800 px-4 py-2.5 outline-none focus:border-accent"
        >
          <option value="all">All statuses</option>
          <option value="published">Published</option>
          <option value="draft">Draft</option>
        </select>
      </div>

      {(error || reports.isError) && (
        <p className="mb-4 rounded-lg bg-danger/10 px-4 py-3 text-sm text-danger">
          {error || (reports.error as Error).message}
        </p>
      )}

      <div className="overflow-x-auto rounded-2xl border border-line bg-navy-800">
        <table className="w-full min-w-[760px] text-left text-sm">
          <thead className="border-b border-line text-muted">
            <tr>
              <th className="px-5 py-3 font-medium">Title</th>
              <th className="px-5 py-3 font-medium">Category</th>
              <th className="px-5 py-3 font-medium">Access</th>
              <th className="px-5 py-3 font-medium">Status</th>
              <th className="px-5 py-3 font-medium">Created</th>
              <th className="px-5 py-3 text-right font-medium">Actions</th>
            </tr>
          </thead>
          <tbody>
            {reports.isLoading && (
              <tr><td colSpan={6} className="px-5 py-6 text-muted">Loading...</td></tr>
            )}
            {!reports.isLoading && rows.length === 0 && (
              <tr><td colSpan={6} className="px-5 py-6 text-muted">No reports found.</td></tr>
            )}
            {rows.map((r) => (
              <tr key={r.id} className="border-b border-line last:border-b-0">
                <td className="px-5 py-3">
                  <p className="font-medium">{r.title}</p>
                  {!r.hasFile && <p className="text-xs text-muted">No PDF</p>}
                </td>
                <td className="px-5 py-3 text-muted">{r.category}</td>
                <td className="px-5 py-3 text-muted">{r.access === 'free' ? 'Free' : 'Paid'}</td>
                <td className="px-5 py-3">
                  <span
                    className={`rounded-full px-3 py-1 text-xs font-semibold ${
                      r.published ? 'bg-success/15 text-success' : 'bg-warning/15 text-warning'
                    }`}
                  >
                    {r.published ? 'Published' : 'Draft'}
                  </span>
                </td>
                <td className="px-5 py-3 text-muted">{fmtDate(r.createdAt)}</td>
                <td className="px-5 py-3">
                  <div className="flex justify-end gap-2 text-xs">
                    <button
                      disabled={act.isPending || !!progress}
                      onClick={() => pickPdf(r)}
                      className="rounded-lg border border-line px-3 py-1.5 text-muted hover:bg-navy-700 disabled:opacity-50"
                    >
                      {r.hasFile ? 'Replace PDF' : 'Upload PDF'}
                    </button>
                    {r.hasFile && (
                      <button
                        disabled={act.isPending || !!progress}
                        onClick={() => {
                          if (window.confirm(`Remove PDF from "${r.title}"?`)) {
                            act.mutate(() => removeReportPdf(r))
                          }
                        }}
                        className="rounded-lg border border-line px-3 py-1.5 text-muted hover:bg-navy-700 disabled:opacity-50"
                      >
                        Remove PDF
                      </button>
                    )}
                    <button
                      onClick={() => setForm({ open: true, existing: r })}
                      className="rounded-lg border border-line px-3 py-1.5 text-muted hover:bg-navy-700"
                    >
                      Edit
                    </button>
                    <button
                      disabled={act.isPending}
                      onClick={() => act.mutate(() => setReportPublished(r, !r.published))}
                      className="rounded-lg border border-line px-3 py-1.5 text-muted hover:bg-navy-700 disabled:opacity-50"
                    >
                      {r.published ? 'Unpublish' : 'Publish'}
                    </button>
                    <button
                      disabled={act.isPending}
                      onClick={() => {
                        if (window.confirm(`Delete "${r.title}" permanently?`)) {
                          act.mutate(() => deleteReport(r))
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
        <ReportForm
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