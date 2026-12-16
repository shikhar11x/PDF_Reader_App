import { effectiveStatus, type Subscription } from '../lib/types'

interface StatusBadgeProps {
  sub: Subscription
}

export default function StatusBadge({ sub }: StatusBadgeProps) {
  const status = effectiveStatus(sub)
  const badge = {
    active: { label: 'Active', className: 'bg-success/15 text-success' },
    expired: { label: 'Expired', className: 'bg-warning/15 text-warning' },
    cancelled: { label: 'Cancelled', className: 'bg-danger/10 text-danger' },
    none: { label: 'Free', className: 'bg-navy-700 text-muted' },
  }[status]

  return (
    <span
      className={`inline-flex rounded-full px-2.5 py-1 text-xs font-medium ${badge.className}`}
    >
      {badge.label}
    </span>
  )
}