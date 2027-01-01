# My Weight Website

Marketing website for My Weight - a private weight tracking app for iOS and macOS.

## Tech Stack

- **Framework:** React 19 + TypeScript
- **Build Tool:** Vite
- **Styling:** Custom CSS with theme support
- **Routing:** React Router (Hash routing for GitHub Pages)
- **Motion:** CSS transitions with reduced-motion support
- **Icons:** Lucide React

## Development

```bash
# Install dependencies
npm install

# Start dev server
npm run dev

# Build for production
npm run build

# Preview production build
npm run preview

# Lint code
npm run lint
```

## iPhone Duo and iPad screenshots

The homepage separates the current App Store download from **Coming in 2.0** (`/#/#coming-in-2`). The preview switches between three Today layouts and uses the site's light, dark or system appearance. Select a screenshot to open the full-size website copy. Keep the preview separate from the released features (`/#/#features`) and the app's structured data until 2.0 is available.

The [1200 × 630 social preview](./public/coming-in-2.png) pairs the app icon with the dark Today screen on the open Duo. At release, update the homepage, this artwork, the search and social copy in [index.html](./index.html), and the preview image listings in the [sitemap](./public/sitemap.xml) together.

These English (US) simulator captures use fictional measurements, notes and a goal. Today shows different arrangements of the app's customizable cards. Each scene is available in **light** and **dark**:

- [Native originals](../appstore/screenshots/en-US/): `<device>/<scene>-<appearance>.png`. Unframed sRGB images with no alpha channel.
- Website copies: `/screenshots/<appearance>/<device>-<scene>.webp` ([light](./public/screenshots/light/), [dark](./public/screenshots/dark/)). Downsampled to a 1,440 px long edge, then encoded losslessly. Use the dimensions below to preserve the aspect ratio.

| Device | Scenes | Original (px) | Website (px) |
| --- | --- | --- | --- |
| `iphone-duo-open` | `today`, `chart-entry`, `chart-month`, `timeline`, `achievements` | 2853 × 2007 | 1440 × 1013 |
| `iphone-duo-closed` | `today` | 1398 × 2034 | 990 × 1440 |
| `ipad-13` (landscape) | `today`, `timeline`, `achievements` | 2752 × 2064 | 1440 × 1080 |
| `ipad-13` (portrait) | `today-portrait`, `chart-month-portrait` | 2064 × 2752 | 1080 × 1440 |

For example, [Today on the open Duo](./public/screenshots/dark/iphone-duo-open-today.webp) pairs with [the closed view](./public/screenshots/dark/iphone-duo-closed-today.webp). [Today on iPad](./public/screenshots/light/ipad-13-today.webp) includes the calendar and goal pace.

For **promotional App Store screenshots with headlines**, see the [Duo and iPad upload order and regeneration instructions](../appstore/AppStoreListing.md#promotional-screenshots-english-us). The [older framed artwork](./public/screenshots/app-store/) is unchanged.

## SEO Optimization

This website has been fully optimized for search engines. See [SEO_GUIDE.md](./SEO_GUIDE.md) for details on:
- Meta tags and structured data
- robots.txt and sitemap.xml configuration
- Semantic HTML and accessibility
- Performance optimization
- Content strategy and maintenance

### Key SEO Files

- `index.html` - Meta tags, Open Graph, Twitter Cards, Schema.org structured data
- `public/robots.txt` - Search engine crawling directives
- `public/sitemap.xml` - Site structure for search engines
- `public/humans.txt` - Team and technology credits

## Deployment

The site is deployed to a custom domain. The production URL is:
https://myweighttracker.app

Configure `myweighttracker.app` as the custom domain in the repository's GitHub Pages settings, point its DNS records to GitHub Pages, and enable HTTPS.

## React + TypeScript + Vite

This template provides a minimal setup to get React working in Vite with HMR and some ESLint rules.

Currently, two official plugins are available:

- [@vitejs/plugin-react](https://github.com/vitejs/vite-plugin-react/blob/main/packages/plugin-react) uses [Babel](https://babeljs.io/) (or [oxc](https://oxc.rs) when used in [rolldown-vite](https://vite.dev/guide/rolldown)) for Fast Refresh
- [@vitejs/plugin-react-swc](https://github.com/vitejs/vite-plugin-react/blob/main/packages/plugin-react-swc) uses [SWC](https://swc.rs/) for Fast Refresh

## React Compiler

The React Compiler is not enabled on this template because of its impact on dev & build performances. To add it, see [this documentation](https://react.dev/learn/react-compiler/installation).

## Expanding the ESLint configuration

If you are developing a production application, we recommend updating the configuration to enable type-aware lint rules:

```js
export default defineConfig([
  globalIgnores(['dist']),
  {
    files: ['**/*.{ts,tsx}'],
    extends: [
      // Other configs...

      // Remove tseslint.configs.recommended and replace with this
      tseslint.configs.recommendedTypeChecked,
      // Alternatively, use this for stricter rules
      tseslint.configs.strictTypeChecked,
      // Optionally, add this for stylistic rules
      tseslint.configs.stylisticTypeChecked,

      // Other configs...
    ],
    languageOptions: {
      parserOptions: {
        project: ['./tsconfig.node.json', './tsconfig.app.json'],
        tsconfigRootDir: import.meta.dirname,
      },
      // other options...
    },
  },
])
```

You can also install [eslint-plugin-react-x](https://github.com/Rel1cx/eslint-react/tree/main/packages/plugins/eslint-plugin-react-x) and [eslint-plugin-react-dom](https://github.com/Rel1cx/eslint-react/tree/main/packages/plugins/eslint-plugin-react-dom) for React-specific lint rules:

```js
// eslint.config.js
import reactX from 'eslint-plugin-react-x'
import reactDom from 'eslint-plugin-react-dom'

export default defineConfig([
  globalIgnores(['dist']),
  {
    files: ['**/*.{ts,tsx}'],
    extends: [
      // Other configs...
      // Enable lint rules for React
      reactX.configs['recommended-typescript'],
      // Enable lint rules for React DOM
      reactDom.configs.recommended,
    ],
    languageOptions: {
      parserOptions: {
        project: ['./tsconfig.node.json', './tsconfig.app.json'],
        tsconfigRootDir: import.meta.dirname,
      },
      // other options...
    },
  },
])
```
