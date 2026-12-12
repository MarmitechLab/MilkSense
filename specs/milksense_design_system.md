---
name: "MilkSense — Smart Milking System"
description: "Clean, friendly, modern farm-tech design system for the MilkSense Brazilian dairy monitoring mobile app."
---

## Overview

MilkSense is a modern farm-tech mobile application designed for Brazilian dairy farms and optimized for clear, engaging presentation at a school science fair. The visual direction pairs a trustworthy agricultural forest green (`#2E7D32`) with crisp white cards (`16px` rounded corners, soft ambient elevation) over a light neutral canvas (`#F5F5F5`). Domain-coded accents—blue for milk volume, orange for feed weight, purple for milk price, and red for 30% production-drop health alerts—make real-time ESP32/MQTT telemetry immediately scannable for farmers and fair visitors alike.

## Colors

Brand and domain-specific semantic colors stay consistent across the app in light mode:

- **Primary (`#2E7D32`)**: Dark agricultural green for the top AppBar, primary action buttons ("Finalizar Ordenha"), and active navigation states.
- **Secondary (`#E8F5E9`)**: Soft pastel mint-green for highlighted status badges, active filter backgrounds, and secondary containers.
- **Domain Accents**:
  - **Milk (`#1976D2`)**: Blue for milk liters, Mimosa's RFID Blue Card badge, and milk production chart series.
  - **Feed (`#F57C00`)**: Warm orange for feed (ração) metrics and icons, paired with a high-contrast dark amber text tone (`#B85000`) on light surfaces.
  - **Price (`#7B1FA2`)**: Purple for price per liter (`R$ 2,80`) and financial indicators.
  - **Alert (`#BA1A1A` / `#FFEDEA`)**: High-visibility red alert card for the 30% production drop health warning.

```yaml
colors:
  primary: "#2E7D32"
  on-primary: "#FFFFFF"
  secondary: "#E8F5E9"
  on-secondary: "#131E17"
  background: "#F5F5F5"
  on-background: "#181D17"
  surface: "#FFFFFF"
  on-surface: "#181D17"
  surface-container: "#EEF2E8"
  on-surface-variant: "#434841"
  outline: "#747970"
  outline-variant: "#E0E4DA"
  milk-blue: "#1976D2"
  on-milk-blue: "#FFFFFF"
  milk-blue-container: "#EBF1FF"
  on-milk-blue-container: "#001C3A"
  feed-orange: "#F57C00"
  on-feed-orange: "#181D17"
  feed-orange-text: "#B85000"
  feed-orange-container: "#FFF3E0"
  on-feed-orange-container: "#3B1800"
  price-purple: "#7B1FA2"
  on-price-purple: "#FFFFFF"
  price-purple-container: "#F3E5F5"
  on-price-purple-container: "#2A003D"
  success: "#2E7D32"
  on-success: "#FFFFFF"
  success-container: "#E8F5E9"
  on-success-container: "#002204"
  error: "#BA1A1A"
  on-error: "#FFFFFF"
  error-container: "#FFEDEA"
  on-error-container: "#410002"
```

## Typography

**Poppins** gives headings, cow names, and large metric numbers a friendly, geometric presence, while **Roboto** keeps labels, timestamps, and secondary metadata crisp and readable on a 390px mobile screen. Numeric values use `tabular-nums` so live telemetry updates never jitter.

```yaml
typography:
  display-lg:
    fontFamily: "Poppins"
    fontSize: 36px
    fontWeight: 700
    lineHeight: 44px
    letterSpacing: -0.5px
  display-lg-mobile:
    fontFamily: "Poppins"
    fontSize: 28px
    fontWeight: 700
    lineHeight: 36px
    letterSpacing: -0.25px
  headline-lg:
    fontFamily: "Poppins"
    fontSize: 22px
    fontWeight: 700
    lineHeight: 28px
    letterSpacing: -0.2px
  headline-md:
    fontFamily: "Poppins"
    fontSize: 18px
    fontWeight: 600
    lineHeight: 24px
    letterSpacing: 0px
  title-md:
    fontFamily: "Poppins"
    fontSize: 16px
    fontWeight: 600
    lineHeight: 22px
    letterSpacing: 0px
  body-md:
    fontFamily: "Roboto"
    fontSize: 14px
    fontWeight: 400
    lineHeight: 20px
    letterSpacing: 0.1px
  body-sm:
    fontFamily: "Roboto"
    fontSize: 12px
    fontWeight: 400
    lineHeight: 16px
    letterSpacing: 0.2px
  label-lg:
    fontFamily: "Roboto"
    fontSize: 14px
    fontWeight: 500
    lineHeight: 20px
    letterSpacing: 0.1px
  label-sm:
    fontFamily: "Roboto"
    fontSize: 11px
    fontWeight: 500
    lineHeight: 14px
    letterSpacing: 0.3px
```

## Layout & Spacing

Mobile-first `390px` viewport using a single-column fluid grid with `16px` horizontal page gutters and `12px`–`16px` gaps between cards. Metric grids use a 2-column CSS grid (`grid-cols-2`) with equal-height cards. A persistent bottom navigation bar (`Home`, `Histórico`, `Vacas`, `Gráfico`) anchors the 4 core destinations.

```yaml
spacing:
  gutter-xs: 4px
  gutter-sm: 8px
  gutter-md: 12px
  gutter-lg: 16px
  gutter-xl: 24px
  section: 24px
  page-margin: 16px
```

## Elevation & Depth

Cards sit on a `#FFFFFF` surface over a `#F5F5F5` canvas using soft, diffused ambient shadows (`0 2px 10px rgba(24, 29, 23, 0.06)`) rather than heavy borders, giving the interface a clean Flutter / Material 3 tactile warmth.

## Shapes

Generous `16px` rounded corners (`rounded-lg`) define all primary cards, matching the friendly farm-tech aesthetic. Action buttons and filter chips use `12px` or `full` pill radii.

```yaml
rounded:
  sm: 8px
  DEFAULT: 12px
  md: 12px
  lg: 16px
  xl: 20px
  full: 9999px
```

## Motion & Micro-interaction

Interactions feel responsive and grounded: state changes settle in `120ms`, and live telemetry pulses or view transitions use smooth `220ms` ease-out curves while respecting `prefers-reduced-motion`.

```yaml
motion:
  state-change:
    duration: 120ms
    delay: 0ms
    timingFunction: ease-out
  surface-enter:
    duration: 220ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0, 0, 1)
```

## Voice & Content Strategy

- **Language & Tone**: Portuguese (Brazil), friendly, clear, and practical for farmers and school-fair visitors.
- **Formatting**: Brazilian decimal comma for currency (`R$ 8,50`, `R$ 2,80`) and clear metric units (`5.2 L` / `12.0 L`, `3.50 kg`).
- **Action Labels**: Direct verb phrases (`Finalizar Ordenha`, `Ver Detalhes`, `Exportar`).

## Components

Component implementations live as individual HTML sticker sheet files in
`components/`. Each file contains the canonical, styled HTML components with
`<!-- COMPONENT: name -->` comment markers. Read each file before use.

- **Alert** → `@components/alert.html` — `alert-info`
- **Button** → `@components/button.html` — `button-primary`, `button-icon`, `button-with-icon`
- **Card** → `@components/card.html` — `card-elevated`, `card-action`, `card-interactive`, `card-interactive-2`
- **Chip** → `@components/chip.html` — `chip-action`, `chip-input`, `chip-with-icon`
