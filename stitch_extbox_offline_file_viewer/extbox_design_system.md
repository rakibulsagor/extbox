---
name: "ExtBox"
description: "Calm, fast, private offline Android file preview design system with dark-first surfaces, warm gold selection accents, and strict 8dp geometry."
---

## Overview

ExtBox is an offline, read-only Android file preview app built around a single idea: *"A box that opens any file."* The interface stays quiet so files remain the hero. Navigation is direct—one tap previews any supported file inside ExtBox's unified viewer, and long press opens a calm bottom sheet for file actions. There are no accounts, no sync badges, no edit chrome, and no visual noise.

The visual direction is **Quiet Utilitarian Minimalism**: deep charcoal surfaces (`#121212` and `#1E1E1E`) in the default dark mode, crisp off-white surfaces (`#FAFAFA` and `#FFFFFF`) in the optional light mode, flat cards with hairline separation instead of drop shadows, and warm gold (`#E8C468`) reserved strictly for primary actions and active selection.

## Colors

Dark mode is the default polarity; light mode is available in Settings. Warm gold (`#E8C468`) is used **only** for primary actions, active toggles, and selection states. On light surfaces, gold text is forbidden for legibility—use `#7A5C00` (`light-accent-text`) instead. Danger red (`#EF5350` dark / `#C62828` light) is reserved strictly for destructive actions such as permanent delete.

```yaml
colors:
  accent: "#E8C468"
  on-accent: "#121212"
  dark:
    background: "#121212"
    on-background: "#EDEDED"
    surface: "#1E1E1E"
    on-surface: "#EDEDED"
    surface-elevated: "#262626"
    on-surface-elevated: "#EDEDED"
    subtext: "#9E9E9E"
    outline: "#2C2C2C"
    accent-text: "#E8C468"
    accent-container: "#3E2E00"
    on-accent-container: "#FFDF93"
    danger: "#EF5350"
    on-danger: "#121212"
  light:
    background: "#FAFAFA"
    on-background: "#1A1A1A"
    surface: "#FFFFFF"
    on-surface: "#1A1A1A"
    surface-elevated: "#F2F2F2"
    on-surface-elevated: "#1A1A1A"
    subtext: "#616161"
    outline: "#E0E0E0"
    accent-text: "#7A5C00"
    accent-container: "#FFEFD0"
    on-accent-container: "#3E2E00"
    danger: "#C62828"
    on-danger: "#FFFFFF"
```

## Typography

All UI text uses **Roboto** with a disciplined three-tier hierarchy: `20px` for screen and viewer titles, `16px` for file and folder names, and `12px` for metadata, counts, timestamps, and paths. **Roboto Mono** is used for code/CSV inspection and file paths. Numeric metadata (file sizes, item counts, durations, page numbers) uses `tabular-nums`.

Icons: Material Symbols Rounded

```yaml
typography:
  title:
    fontFamily: "Roboto"
    fontSize: 20px
    fontWeight: 500
    lineHeight: 28px
    letterSpacing: 0px
  file-name:
    fontFamily: "Roboto"
    fontSize: 16px
    fontWeight: 400
    lineHeight: 24px
    letterSpacing: 0.1px
  file-name-medium:
    fontFamily: "Roboto"
    fontSize: 16px
    fontWeight: 500
    lineHeight: 24px
    letterSpacing: 0.1px
  details:
    fontFamily: "Roboto"
    fontSize: 12px
    fontWeight: 400
    lineHeight: 16px
    letterSpacing: 0.2px
  details-medium:
    fontFamily: "Roboto"
    fontSize: 12px
    fontWeight: 500
    lineHeight: 16px
    letterSpacing: 0.2px
  code-sm:
    fontFamily: "Roboto Mono"
    fontSize: 12px
    fontWeight: 400
    lineHeight: 18px
    letterSpacing: 0px
```

## Layout & Spacing

Every screen follows an **8dp spacing grid** with `16px` horizontal page margins and `8px` or `12px` gaps between list rows and grid tiles. Interactive controls and list rows maintain a minimum **48dp (`48px`) touch target**. Screens share a consistent top bar (`56px` height) housing the title, refresh, search, and grid/list toggle where applicable.

```yaml
spacing:
  grid-xs: 4px
  grid-sm: 8px
  grid-md: 16px
  grid-lg: 24px
  grid-xl: 32px
  touch-min: 48px
  topbar: 56px
```

## Elevation & Depth

ExtBox uses **flat cards** with zero drop shadows. Depth is expressed purely through background-to-surface tonal stepping (`#121212` → `#1E1E1E` in dark; `#FAFAFA` → `#FFFFFF` in light) and subtle `1px` `outline` borders where visual separation is needed (such as grid tiles, bottom sheets, and code tables).

## Shapes

Cards, file tiles, buttons, and search fields use **12dp (`12px`)** corner radii. Bottom sheets use `20px` top corners. Chips and pills use `9999px` (`rounded-full`).

```yaml
rounded:
  sm: 8px
  DEFAULT: 12px
  md: 12px
  lg: 16px
  sheet: 20px
  full: 9999px
```

## Motion & Micro-interaction

Motion is calm, linear-decelerating, and strictly **200ms** for fade and slide transitions (bottom sheets, viewer overlays, search bar reveal). **No bounce** or spring overshoot is permitted anywhere.

```yaml
motion:
  fade-slide:
    duration: 200ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0, 0, 1)
  state-change:
    duration: 150ms
    delay: 0ms
    timingFunction: ease-out
```

## Voice & Content Strategy

Copy is calm, direct, and sentence-case. Actions name their exact outcome (*"Choose folder"*, *"Clear recent"*, *"Open with"*, *"Move to Recycle Bin"*). Empty, loading, and error states are brief and helpful without marketing fluff. File sizes use binary/SI-clear units (`KB`, `MB`, `GB`), and dates use concise `Dec 26, 2026` or relative `2h ago` formatting.

## Components

Component implementations live as individual HTML sticker sheet files in
`components/`. Each file contains the canonical, styled HTML components with
`<!-- COMPONENT: name -->` comment markers. Read each file before use.

- **Button** → `@components/button.html` — `button-primary`, `button-icon`, `button-with-icon`
- **Card** → `@components/card.html` — `card-elevated`, `card-action`, `card-interactive`, `card-interactive-2`
- **List** → `@components/list.html` — `list-single`, `list-two-line`, `list-leading-icon`, `list-trailing-action`, `list-interactive`, `list-interactive-2`
- **Modal** → `@components/modal.html` — `modal-standard`, `modal-alert`, `modal-drawer`
- **Typography** → `@components/typography.html` — `typography-display`, `typography-body`, `typography-label`
