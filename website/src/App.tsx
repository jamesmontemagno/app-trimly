import { useEffect, useLayoutEffect, useState } from 'react'
import { HashRouter as Router, Routes, Route, Link, useLocation, useNavigationType } from 'react-router-dom'
import { Sun, Moon, Monitor } from 'lucide-react'
import './App.css'
import LandingPage, { AppStoreLink } from './pages/LandingPage'
import PrivacyPage from './pages/Privacy'
import TermsPage from './pages/Terms'

const themes = [
  { value: 'light', label: 'Switch to light theme', Icon: Sun },
  { value: 'dark', label: 'Switch to dark theme', Icon: Moon },
  { value: 'system', label: 'Use system theme', Icon: Monitor }
] as const

type Theme = (typeof themes)[number]['value']
const systemDark = window.matchMedia('(prefers-color-scheme: dark)')

function AppShell() {
  const [theme, setTheme] = useState<Theme>(() => {
    const saved = localStorage.getItem('theme')
    return saved === 'light' || saved === 'dark' ? saved : 'system'
  })
  const [prefersDark, setPrefersDark] = useState(systemDark.matches)
  const resolvedTheme = theme === 'system' ? (prefersDark ? 'dark' : 'light') : theme

  useEffect(() => {
    const update = () => setPrefersDark(systemDark.matches)
    systemDark.addEventListener('change', update)
    return () => systemDark.removeEventListener('change', update)
  }, [])

  useLayoutEffect(() => {
    document.documentElement.classList.toggle('dark', resolvedTheme === 'dark')
  }, [resolvedTheme])

  const location = useLocation()
  const navigation = useNavigationType()
  useEffect(() => {
    const section = location.hash && document.getElementById(location.hash.slice(1))
    if (section) {
      // Let the browser restore history before following the fragment inside the hash route.
      const frame = requestAnimationFrame(() => {
        section.focus({ preventScroll: true })
        const smooth = navigation !== 'POP' && !window.matchMedia('(prefers-reduced-motion: reduce)').matches
        section.scrollIntoView({ behavior: smooth ? 'smooth' : 'instant' })
      })
      return () => cancelAnimationFrame(frame)
    }
    if (navigation !== 'POP') {
      document.querySelector('main')?.focus({ preventScroll: true })
      window.scrollTo(0, 0)
    }
  }, [location, navigation])

  return (
    <>
      <header className="header">
        <div className="container header-content">
          <Link className="logo" to="/" aria-label="My Weight home">My Weight</Link>
          <nav className="nav" aria-label="Main navigation">
            <Link to="/#coming-in-2">Coming in 2.0</Link>
            <Link to="/#features">Features</Link>
            <AppStoreLink compact />
          </nav>
          <div className="theme-toggle" role="group" aria-label="Theme selection">
            {themes.map(({ value, label, Icon }) => (
              <button
                key={value} type="button" aria-label={label} title={label}
                aria-pressed={theme === value}
                onClick={() => {
                  setTheme(value)
                  localStorage.setItem('theme', value)
                }}
              >
                <Icon size={18} aria-hidden="true" />
              </button>
            ))}
          </div>
        </div>
      </header>

      <main tabIndex={-1}>
        <Routes>
          <Route path="/" element={<LandingPage resolvedTheme={resolvedTheme} />} />
          <Route path="/privacy" element={<PrivacyPage />} />
          <Route path="/terms" element={<TermsPage />} />
        </Routes>
      </main>

      <footer className="footer">
        <div className="container footer-content">
          <p>© {new Date().getFullYear()} Refractored. All rights reserved.</p>
          <nav className="footer-links" aria-label="Footer navigation">
            <Link to="/terms">Terms of Service</Link>
            <Link to="/privacy">Privacy Policy</Link>
            <a href="https://github.com/jamesmontemagno/app-trimly" target="_blank" rel="noopener noreferrer">GitHub</a>
          </nav>
        </div>
      </footer>
    </>
  )
}

export default function App() {
  return <Router><AppShell /></Router>
}
