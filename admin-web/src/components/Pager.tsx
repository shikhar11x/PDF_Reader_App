export default function Pager({
  page,
  pages,
  onChange,
}: {
  page: number
  pages: number
  onChange: (p: number) => void
}) {
  if (pages <= 1) return null
  const btn =
    'rounded-lg border border-line px-3 py-1.5 text-sm text-muted hover:bg-navy-700 disabled:opacity-40'
  return (
    <div className="mt-4 flex items-center justify-end gap-3">
      <button className={btn} disabled={page <= 1} onClick={() => onChange(page - 1)}>
        Previous
      </button>
      <span className="text-sm text-muted">
        Page {page} of {pages}
      </span>
      <button className={btn} disabled={page >= pages} onClick={() => onChange(page + 1)}>
        Next
      </button>
    </div>
  )
}