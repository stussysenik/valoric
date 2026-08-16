# Chrome Store Designer

A Chrome extension that helps you design and preview your Chrome Web Store
listing with clear constraints and live validation.

## What it does

- **Listing tab** — Fill in store metadata (name, descriptions, category, purpose)
  with real-time character counters and Chrome Web Store constraint validation
- **Assets tab** — Upload your icon (128×128), screenshots (1-5), and promotional
  images with dimension guidelines
- **Preview tab** — See a live preview of how your listing will look in the Chrome
  Web Store as you type
- **Export** — Download your listing data as JSON for use in your publishing workflow

## Chrome Web Store constraints enforced

| Field | Limit |
|-------|-------|
| Extension Name | max 45 chars |
| Short Description | max 132 chars |
| Single Purpose | max 132 chars |
| Detailed Description | max 13,000 chars |
| Screenshots | 1-5 required |

## Install (unpacked)

1. Open `chrome://extensions/`
2. Enable **Developer mode** (top right)
3. Click **Load unpacked**
4. Select this `chrome-store-designer/` directory
5. The extension icon appears in your toolbar — click to open the designer

## Architecture

```
chrome-store-designer/
├── manifest.json        # Manifest V3
├── popup.html           # Designer UI
├── popup.js             # Main orchestrator
├── styles.css           # Valoric design tokens (dark theme)
├── icons/               # Extension icons (16/48/128)
│   ├── icon16.png
│   ├── icon48.png
│   └── icon128.png
├── lib/
│   ├── validation.js    # CWS constraint validation
│   ├── storage.js       # chrome.storage.local persistence
│   └── preview.js       # Live preview updates
└── README.md            # This file
```

## Persistence

Listing data is saved to `chrome.storage.local` (falls back to `localStorage`
when `chrome.storage` is unavailable). Your work survives browser restarts.

## Export

The Export button downloads a JSON file with all listing metadata, ready to be
used in your Chrome Web Store publishing workflow.

## Design system

Styles follow the Valoric design tokens — 12 dark theme colors, 6 type sizes,
9 spacing values, 5 radii, 5 motion durations. No hex literals outside the
token set.

## NOT PROVEN

- That the preview exactly matches the real Chrome Web Store rendering (the
  store's CSS changes periodically; this is a structural approximation)
- That screenshots uploaded at non-recommended dimensions will be accepted by
  the store (the store may reject or crop them)
- That the export JSON matches the exact schema the Chrome Web Store publisher
  API expects (it captures the metadata; API mapping is a separate step)
