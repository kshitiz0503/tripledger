---
name: "TripLedger — Proof-First Travel Finance"
description: "A clean, light-first mobile fintech design system pairing deep navy authority with crisp white cards, subtle blue surfaces, and high-clarity semantic status tokens."
---

## Overview

TripLedger is the visual language for **Trip Expense & Proof Tracker**, an evidence-first group expense application for friends travelling together. Designed for a 390 × 844 px mobile viewport with Flutter implementation parity, the system prioritizes trust, legibility, and zero-ambiguity financial accounting.

The aesthetic blends **Minimalism** with **Modern Fintech**: generous white card surfaces (`surface-container-lowest`), cool blue-tinted background layers (`surface`, `surface-container-low`), deep navy primary actions (`primary-container`), and strict semantic status color-coding so every confirmed, pending, or disputed expense is unmistakable at a glance. Excessive gradients, glassmorphism, and decorative animations are deliberately excluded.

## Colors

Deep navy anchors primary navigation, totals, and primary CTAs. Subtle blue tints establish surface hierarchy without heavy borders, while semantic green, orange, and red are reserved strictly for transaction verification states.

- **Primary (Deep Navy):** Used for primary buttons, active balance headers, and high-emphasis interactive controls.
- **Secondary (Subtle Blue):** Used for active navigation indicators, links, split-mode toggles, and interactive focus states.
- **Semantic Status Tokens:** Green (`confirmed`) for verified expenses and completed settlements; Orange (`pending`) for expenses awaiting member confirmation; Red (`disputed`) for flagged or contested expenses.

```yaml
colors:
  confirmed: "#15803D"
  on-confirmed: "#FFFFFF"
  confirmed-container: "#DCFCE7"
  on-confirmed-container: "#14532D"
  pending: "#C2410C"
  on-pending: "#FFFFFF"
  pending-container: "#FFEDD5"
  on-pending-container: "#7C2D12"
  disputed: "#BA1A1A"
  on-disputed: "#FFFFFF"
  disputed-container: "#FFDAD6"
  on-disputed-container: "#93000A"
  light:
    primary: "#001229"
    on-primary: "#FFFFFF"
    primary-container: "#0F2744"
    on-primary-container: "#D4E3FF"
    secondary: "#0051D5"
    on-secondary: "#FFFFFF"
    secondary-container: "#DBE1FF"
    on-secondary-container: "#00174B"
    tertiary: "#324866"
    on-tertiary: "#FFFFFF"
    tertiary-container: "#EBF1FF"
    on-tertiary-container: "#021C39"
    error: "#BA1A1A"
    on-error: "#FFFFFF"
    error-container: "#FFDAD6"
    on-error-container: "#93000A"
    background: "#F8F9FF"
    on-background: "#0B1C30"
    surface: "#F8F9FF"
    surface-dim: "#CBDBF5"
    surface-bright: "#FFFFFF"
    surface-container-lowest: "#FFFFFF"
    surface-container-low: "#EFF4FF"
    surface-container: "#E5EEFF"
    surface-container-high: "#DCE9FF"
    surface-container-highest: "#D3E4FE"
    on-surface: "#0B1C30"
    surface-variant: "#E0E2EA"
    on-surface-variant: "#44474D"
    outline: "#74777E"
    outline-variant: "#C4C6CE"
    inverse-surface: "#213145"
    inverse-on-surface: "#EAF1FF"
    inverse-primary: "#B2C8ED"
  dark:
    primary: "#B2C8ED"
    on-primary: "#1B314F"
    primary-container: "#0F2744"
    on-primary-container: "#D4E3FF"
    secondary: "#B4C5FF"
    on-secondary: "#002A78"
    secondary-container: "#0053DB"
    on-secondary-container: "#EEF0FF"
    tertiary: "#97ACD0"
    on-tertiary: "#021C39"
    tertiary-container: "#1B314F"
    on-tertiary-container: "#D4E3FF"
    error: "#FFB4AB"
    on-error: "#690005"
    error-container: "#93000A"
    on-error-container: "#FFDAD6"
    background: "#031427"
    on-background: "#D3E4FE"
    surface: "#031427"
    surface-dim: "#031427"
    surface-bright: "#2A3A4F"
    surface-container-lowest: "#000F21"
    surface-container-low: "#0B1C30"
    surface-container: "#102034"
    surface-container-high: "#1B2B3F"
    surface-container-highest: "#26364A"
    on-surface: "#D3E4FE"
    surface-variant: "#44474D"
    on-surface-variant: "#C4C6CE"
    outline: "#8E9198"
    outline-variant: "#44474D"
    inverse-surface: "#D3E4FE"
    inverse-on-surface: "#213145"
    inverse-primary: "#4A5F7F"
```

## Typography

**Afacad Flux** gives financial totals and screen headers a crisp geometric presence, paired with **Instrument Sans** for ultra-legible body copy, member names, and form labels. **Spline Sans Mono** renders timestamps, GPS coordinates, receipt reference IDs, and currency amounts with `tabular-nums`.

```yaml
typography:
  display-lg:
    fontFamily: "Afacad Flux"
    fontSize: 36px
    fontWeight: 700
    lineHeight: 42px
    letterSpacing: -0.5px
  display-lg-mobile:
    fontFamily: "Afacad Flux"
    fontSize: 30px
    fontWeight: 700
    lineHeight: 36px
    letterSpacing: -0.4px
  headline-lg:
    fontFamily: "Afacad Flux"
    fontSize: 28px
    fontWeight: 700
    lineHeight: 34px
    letterSpacing: -0.3px
  headline-lg-mobile:
    fontFamily: "Afacad Flux"
    fontSize: 24px
    fontWeight: 700
    lineHeight: 30px
    letterSpacing: -0.25px
  headline-md:
    fontFamily: "Afacad Flux"
    fontSize: 20px
    fontWeight: 600
    lineHeight: 26px
    letterSpacing: -0.15px
  title-lg:
    fontFamily: "Instrument Sans"
    fontSize: 18px
    fontWeight: 600
    lineHeight: 24px
    letterSpacing: -0.1px
  title-md:
    fontFamily: "Instrument Sans"
    fontSize: 16px
    fontWeight: 600
    lineHeight: 22px
    letterSpacing: 0px
  body-lg:
    fontFamily: "Instrument Sans"
    fontSize: 15px
    fontWeight: 400
    lineHeight: 22px
    letterSpacing: 0px
  body-md:
    fontFamily: "Instrument Sans"
    fontSize: 14px
    fontWeight: 400
    lineHeight: 20px
    letterSpacing: 0px
  body-sm:
    fontFamily: "Instrument Sans"
    fontSize: 12px
    fontWeight: 400
    lineHeight: 16px
    letterSpacing: 0.1px
  label-lg:
    fontFamily: "Instrument Sans"
    fontSize: 14px
    fontWeight: 600
    lineHeight: 18px
    letterSpacing: 0.1px
  label-md:
    fontFamily: "Instrument Sans"
    fontSize: 12px
    fontWeight: 600
    lineHeight: 16px
    letterSpacing: 0.2px
  label-sm:
    fontFamily: "Instrument Sans"
    fontSize: 12px
    fontWeight: 600
    lineHeight: 14px
    letterSpacing: 0.25px
  mono-md:
    fontFamily: "Spline Sans Mono"
    fontSize: 13px
    fontWeight: 500
    lineHeight: 18px
    letterSpacing: 0px
  mono-sm:
    fontFamily: "Spline Sans Mono"
    fontSize: 12px
    fontWeight: 500
    lineHeight: 14px
    letterSpacing: 0px
```

## Layout & Spacing

Designed for a **390 × 844 px mobile viewport** using a **4-column fluid grid** with `16px` horizontal page margins and `12px` gutters. All vertical rhythm and component padding adhere to a strict **4px / 8px** base scale. Interactive touch targets (buttons, list rows, bottom nav items, chip toggles) maintain a minimum **44px** height for Android and iOS accessibility.

```yaml
spacing:
  gutter-xs: 4px
  gutter-sm: 8px
  gutter-md: 12px
  gutter-lg: 16px
  gutter-xl: 24px
  section: 32px
  page-margin: 16px
```

## Elevation & Depth

Hierarchy relies on **tonal surface stepping** (`surface` → `surface-container-low` → `surface-container-lowest`) paired with subtle `1px` `outline-variant` hairlines and soft, low-opacity navy-tinted shadows (`0 2px 8px rgba(11, 28, 48, 0.05)`) on elevated cards and the prominent Add Expense action button. Avoid heavy drop shadows or frosted-glass blurs.

## Shapes

Friendly yet structured rounding: cards and sheets use `16px` (`rounded-lg`), interactive inputs and buttons use `12px` (`rounded-md`), status badges and member chips use `9999px` (`rounded-full`), and nested receipt thumbnails step down to `8px` (`rounded`).

```yaml
rounded:
  sm: 6px
  DEFAULT: 8px
  md: 12px
  lg: 16px
  xl: 24px
  full: 9999px
```

## Motion & Micro-interaction

Transitions are crisp, purposeful, and restrained—matching native Flutter `Curves.easeOutCubic` behavior. No looping animations or decorative motion.

```yaml
motion:
  state-change:
    duration: 120ms
    delay: 0ms
    timingFunction: ease-out
  surface-enter:
    duration: 240ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0, 0, 1)
  surface-exit:
    duration: 160ms
    delay: 0ms
    timingFunction: cubic-bezier(0.3, 0, 1, 1)
```

## Voice & Content Strategy

- **Tone of voice:** Clear, factual, and reassuring—like a trustworthy travel accountant. Never playful or vague when money or proof is involved.
- **Capitalisation:** Sentence case for all headings, labels, status badges, and buttons (`Add expense`, `Upload receipt photo`, `Mark as settled`).
- **Terminology:** Always distinguish **Paid by** (who fronted the money) from **Added by** (who logged the entry). Use **Confirmed**, **Pending**, and **Disputed** consistently for verification states.
- **Action labels:** Verb-first, outcome-specific (`Save & verify expense`, `Send $42.50 settlement`, `Dispute amount`).
- **Numbers & timestamps:** Use `tabular-nums` for all currency (`$148.50`), timestamps (`Dec 26, 14:32`), and coordinates (`35.6595° N, 139.7004° E`).

## Components

Component implementations live as individual HTML sticker sheet files in
`components/`. Each file contains the canonical, styled HTML components with
`<!-- COMPONENT: name -->` comment markers. Read each file before use.

- **Avatar** → `@components/avatar.html` — `avatar-image`, `avatar-editable`
- **Badge** → `@components/badge.html` — `badge-numeric`, `badge-dot`
- **Button** → `@components/button.html` — `button-primary`, `button-icon`, `button-with-icon`
- **Card** → `@components/card.html` — `card-elevated`, `card-action`, `card-interactive`, `card-interactive-2`
- **Input Field** → `@components/input-field.html` — `input-field-text`, `input-field-icon`
