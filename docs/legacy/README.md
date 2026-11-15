// SUPERSEDED. See docs/app-map.md

# NavigateMyDay (Flutter) — Documentation Index

> Cross-platform mobile rewrite of **NavigateMyDay** using **Flutter** (iOS-first), maintaining 100% feature and backend parity with the existing SwiftUI/SwiftData iOS app.

## Project Identity
- **App Name**: `NavigateMyDay`
- **Bundle ID / Application ID**: `tech.fenna.NavigateMyDay`
- **Primary Target**: iOS first (with cross-platform Android support planned via shared Flutter codebase)
- **Production API**: `https://fenna.tech/api/nmd` (Health: `https://fenna.tech/api/health`)

## Documentation Map
1. **[Design Research & Pattern Comparison](design-research.md)**
   - Industry UI/UX benchmarks researched via Mobbin (iOS).
   - Comparative analysis of layout options and chosen design system & workflow patterns.
2. **[v1 App Storyboard](storyboard-v1.md)**
   - Complete screen-by-screen storyboard for v1 (Standard Mode, Assisted Care Mode, Onboarding, Events, Places, Groups, Settings, and iOS System Surfaces).
   - Screen inventory, navigation map, and key user flows.
3. **[Technical Architecture & Feature Parity Context](technical-architecture.md)**
   - State management, persistence, offline outbox, calendar sync (Apple EventKit, Google Calendar v3, Microsoft Graph v1.0), travel estimation, Maps handoff, and native iOS extension bridges (WidgetKit, CarPlay, App Intents / Siri, BGAppRefresh).
