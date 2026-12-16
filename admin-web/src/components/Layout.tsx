import { NavLink, Outlet } from 'react-router-dom'
import {
  LayoutDashboard,
  Users,
  FileText,
  Megaphone,
  History,
  LogOut,
} from 'lucide-react'
import { useAuth } from '../auth/AuthContext'

const links = [
  { to: '/', label: 'Dashboard', icon: LayoutDashboard, end: true },
  { to: '/users', label: 'Users', icon: Users },
  { to: '/reports', label: 'Reports', icon: FileText },
  { to: '/updates', label: 'Updates', icon: Megaphone },
  { to: '/activity', label: 'Activity logs', icon: History },
]

export default function Layout() {
  const { user, logout } = useAuth()

  return (
    <div className="flex min-h-full flex-col md:flex-row">
      <aside className="flex shrink-0 flex-col border-b border-line bg-navy-800 md:w-64 md:border-b-0 md:border-r">
        <div className="flex items-center gap-3 px-5 py-4 md:py-6">
          <div className="flex h-10 w-10 items-center justify-center rounded-xl border border-accent/50 bg-accent/15">
            <FileText size={20} className="text-accent-soft" />
          </div>
          <span className="text-lg font-bold">PDF Reader</span>
          <button
            onClick={logout}
            aria-label="Log out"
            className="ml-auto rounded-lg border border-line p-2 text-muted hover:bg-navy-700 md:hidden"
          >
            <LogOut size={16} />
          </button>
        </div>

        <nav className="flex gap-1 overflow-x-auto px-3 pb-3 md:flex-1 md:flex-col md:pb-0">
          {links.map(({ to, label, icon: Icon, end }) => (
            <NavLink
              key={to}
              to={to}
              end={end}
              className={({ isActive }) =>
                `flex items-center gap-3 whitespace-nowrap rounded-xl px-4 py-2.5 text-sm font-medium transition ${
                  isActive
                    ? 'bg-accent/15 text-accent-soft'
                    : 'text-muted hover:bg-navy-700'
                }`
              }
            >
              <Icon size={18} />
              {label}
            </NavLink>
          ))}
        </nav>

        <div className="hidden border-t border-line p-4 md:block">
          <p className="mb-3 truncate text-xs text-muted">{user?.email}</p>
          <button
            onClick={logout}
            className="flex w-full items-center gap-2 rounded-xl border border-line px-4 py-2.5 text-sm text-muted transition hover:bg-navy-700"
          >
            <LogOut size={16} /> Log out
          </button>
        </div>
      </aside>

      <main className="flex-1 overflow-y-auto p-6 md:p-8">
        <Outlet />
      </main>
    </div>
  )
}