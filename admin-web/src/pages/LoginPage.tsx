import { useState, type FormEvent } from 'react'
import { Navigate } from 'react-router-dom'
import { FileText } from 'lucide-react'
import { useAuth, NotAdminError } from '../auth/AuthContext'

export default function LoginPage() {
  const { user, isAdmin, login } = useAuth()
  const [email, setEmail] = useState('')
  const [password, setPassword] = useState('')
  const [error, setError] = useState('')
  const [busy, setBusy] = useState(false)

  if (user && isAdmin) return <Navigate to="/" replace />

  const submit = async (e: FormEvent) => {
    e.preventDefault()
    setError('')
    setBusy(true)
    try {
      await login(email, password)
    } catch (err) {
      if (err instanceof NotAdminError) {
        setError(err.message)
      } else {
        setError('Incorrect email or password.')
      }
    } finally {
      setBusy(false)
    }
  }

  return (
    <div className="flex min-h-full items-center justify-center bg-gradient-to-b from-navy-900 to-navy-700 p-6">
      <form
        onSubmit={submit}
        className="w-full max-w-md rounded-2xl border border-line bg-navy-800 p-8 shadow-xl"
      >
        <div className="mb-6 flex items-center gap-3">
          <div className="flex h-12 w-12 items-center justify-center rounded-xl border border-accent/50 bg-accent/15">
            <FileText className="text-accent-soft" />
          </div>
          <div>
            <h1 className="text-xl font-bold">PDF Reader Admin</h1>
            <p className="text-sm text-muted">Sign in to manage the platform</p>
          </div>
        </div>

        <label className="mb-1 block text-sm text-muted">Email</label>
        <input
          type="email"
          required
          value={email}
          onChange={(e) => setEmail(e.target.value)}
          className="mb-4 w-full rounded-xl border border-line bg-navy-900 px-4 py-3 outline-none focus:border-accent"
        />

        <label className="mb-1 block text-sm text-muted">Password</label>
        <input
          type="password"
          required
          value={password}
          onChange={(e) => setPassword(e.target.value)}
          className="mb-4 w-full rounded-xl border border-line bg-navy-900 px-4 py-3 outline-none focus:border-accent"
        />

        {error && (
          <p className="mb-4 rounded-lg bg-danger/10 px-3 py-2 text-sm text-danger">
            {error}
          </p>
        )}

        <button
          type="submit"
          disabled={busy}
          className="w-full rounded-xl bg-accent py-3 font-semibold transition hover:opacity-90 disabled:opacity-50"
        >
          {busy ? 'Signing in...' : 'Sign in'}
        </button>
      </form>
    </div>
  )
}