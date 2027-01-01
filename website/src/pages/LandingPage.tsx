import { useState } from 'react'
import { ArrowUpRight, ZoomIn } from 'lucide-react'
import { Link } from 'react-router-dom'

type Appearance = 'light' | 'dark'

export function AppStoreLink({ compact = false }: { compact?: boolean }) {
  return (
    <a
      href="https://apps.apple.com/us/app/weigh/id6755896878"
      className={compact ? 'store-link' : 'store-button'}
      target="_blank"
      rel="noopener noreferrer"
    >
      {compact ? 'Download' : 'Download on the App Store'}
      <ArrowUpRight size={20} aria-hidden="true" />
      {compact && <span className="visually-hidden">My Weight on the App Store</span>}
    </a>
  )
}

const folded = {
  label: 'Folded Duo', device: 'iphone-duo-closed', width: 990, height: 1440,
  today: 'Today on the folded iPhone Duo stacks your weight, goal progress and seven-day chart.'
}
const open = {
  label: 'Open Duo', device: 'iphone-duo-open', width: 1440, height: 1013,
  today: 'Today on the open iPhone Duo shows your weight and goal progress beside a larger seven-day chart.'
}
const ipad = {
  label: 'iPad', device: 'ipad-13', width: 1440, height: 1080,
  today: 'Today on iPad shows your weight and weekly trend above a calendar of weigh-ins and your pace toward your goal.'
}

function Screenshot({ src, width, height, alt, priority = false }: {
  src: string
  width: number
  height: number
  alt: string
  priority?: boolean
}) {
  return (
    <a
      className="screen"
      style={{ aspectRatio: `${width} / ${height}` }}
      href={src}
      target="_blank"
      rel="noopener noreferrer"
      title="View full size in a new tab"
    >
      <img
        src={src} width={width} height={height} alt={alt}
        loading={priority ? 'eager' : 'lazy'} fetchPriority={priority ? 'high' : 'auto'}
      />
      <span className="zoom" aria-hidden="true"><ZoomIn size={20} /></span>
      <span className="visually-hidden">View full size in a new tab</span>
    </a>
  )
}

function ReleasePreview({ appearance }: { appearance: Appearance }) {
  const [display, setDisplay] = useState(open)
  const images = `${import.meta.env.BASE_URL}screenshots/${appearance}`

  return (
    <section id="coming-in-2" className="preview" tabIndex={-1} aria-labelledby="preview-title">
      <div className="today">
        <div className="container today-layout">
          <div className="today-copy">
            <h2 id="preview-title">Coming in <span>2.0</span></h2>
            <h3>Weigh in. <span>Unfold your week.</span></h3>
            <p>On iPad and the open iPhone Duo, Today can show your weight and goal progress beside a chart of the past week.</p>
            <fieldset className="display-picker">
              <legend className="visually-hidden">Preview Today on</legend>
              {[folded, open, ipad].map(option => (
                <label key={option.device}>
                  <input
                    className="visually-hidden" type="radio" name="display" value={option.device}
                    checked={display === option} onChange={() => setDisplay(option)}
                  />
                  <span>{option.label}</span>
                </label>
              ))}
            </fieldset>
            <p className="sample">All screens show sample data.</p>
          </div>
          <div className="screen-stage">
            <svg className="scale-dial" viewBox="0 0 1000 1000" aria-hidden="true">
              <circle cx="500" cy="500" r="465" pathLength="360" strokeWidth="36" strokeDasharray="0.36 7.64" />
              <circle cx="500" cy="500" r="474" pathLength="360" strokeWidth="18" strokeDasharray="0.24 7.76" strokeDashoffset="4" />
            </svg>
            <Screenshot src={`${images}/${display.device}-today.webp`} width={display.width} height={display.height} alt={display.today} priority />
          </div>
        </div>
      </div>

      <div className="container preview-details">
        <article>
          <div className="screen-stage">
            <Screenshot
              src={`${images}/iphone-duo-open-chart-entry.webp`} width={open.width} height={open.height}
              alt="Charts on iPhone Duo shows a selected weigh-in and its note above the plot, with weekly statistics alongside."
            />
          </div>
          <h3>Keep your place in Charts.</h3>
          <p>Slide across the plot to find a weigh-in, then scroll down for your recap. Your selected point and its note stay with you as you fold or resize.</p>
        </article>
        <article>
          <div className="screen-stage">
            <Screenshot
              src={`${images}/ipad-13-timeline.webp`} width={ipad.width} height={ipad.height}
              alt="Timeline on iPad shows a list of weigh-ins beside the selected measurement, its note and editing options."
            />
          </div>
          <h3>Edit notes beside your history.</h3>
          <p>Pick a weigh-in in Timeline to see its details alongside the list. Narrow the window and your draft stays with that entry. Privacy mode hides both weights and notes.</p>
        </article>
        <div className="readability">
          <span aria-hidden="true">Aa</span>
          <div>
            <h3>More room for larger text</h3>
            <p>Stronger contrast makes labels easier to read. Screens like Achievements rearrange to fit your text size and window.</p>
          </div>
          <a href={`${images}/ipad-13-achievements.webp`} target="_blank" rel="noopener noreferrer">
            See Achievements on iPad <ArrowUpRight size={18} aria-hidden="true" />
          </a>
        </div>
      </div>
    </section>
  )
}

export default function LandingPage({ resolvedTheme }: { resolvedTheme: Appearance }) {
  return (
    <>
      <div className="container hero">
        <div>
          <h1>Your weight, <span>kept private.</span></h1>
          <p>Log weigh-ins and follow your trend on iPhone, iPad and Mac. No account required.</p>
        </div>
        <AppStoreLink />
      </div>

      <ReleasePreview appearance={resolvedTheme} />

      <section id="features" className="section" tabIndex={-1} aria-labelledby="features-title">
        <div className="container features">
          <div>
            <h2 id="features-title">Available now</h2>
            <p>Keep your history on your device or sync it privately through iCloud. No ads or trackers. <Link to="/privacy">Read our privacy policy</Link>.</p>
            <AppStoreLink />
            <p className="price">Free to download, with an optional Pro upgrade.</p>
          </div>
          <dl>
            <dt>Daily weigh-ins</dt>
            <dd>Log more than once a day, add notes and choose how to summarize each day.</dd>
            <dt>Trends and goals</dt>
            <dd>Use moving averages to see past daily swings, spot plateaus and estimate when you’ll reach a goal.</dd>
            <dt>Reminders and milestones</dt>
            <dd>Set reminders around your routine and celebrate logging streaks and progress toward your goal.</dd>
            <dt>Apple Health with Pro</dt>
            <dd>Import weights from Apple Health or save new weigh-ins to Health with your permission.</dd>
          </dl>
        </div>
      </section>
    </>
  )
}
