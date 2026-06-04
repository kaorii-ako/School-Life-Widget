# School Life Widget — Design Spec

**Date:** 2026-06-04  
**Status:** Approved

---

## Overview

A desktop widget app for students. Always-on-desktop transparent overlay (Rainmeter-style) with three draggable glass panels showing school and productivity data. iOS 26 Liquid Glass visual style. Built with Flutter Desktop.

---

## Layout

```
┌─────────────────┬─────────────────┐
│                 │   Calendar      │
│   Todo          │   (intraday)    │
│   (Classroom)   ├─────────────────┤
│                 │   Misc          │
│                 │   (GitHub etc.) │
└─────────────────┴─────────────────┘
```

- **Left panel:** Todo — Google Classroom assignments, sorted by due date
- **Right-top panel:** Calendar — today's Google Calendar events, current event highlighted
- **Right-bottom panel:** Misc — badge counts from Gmail, GitHub, and future integrations

All three panels are independently draggable. Positions persist across restarts.

---

## Tech Stack

| Concern | Library |
|---|---|
| UI framework | Flutter Desktop (Windows + macOS) |
| Window management | `window_manager` — transparent, always-on-desktop, click-through when idle |
| State management | Riverpod — per-provider async state, auto-refresh timers |
| HTTP | Dio with interceptor for automatic token refresh |
| Secure token storage | `flutter_secure_storage` |
| Local data cache | Hive |
| Visual style | Custom GLSL fragment shaders + `BackdropFilter` |

---

## Architecture

Structured monolith. Each integration is a class implementing `IntegrationProvider`. Panels consume providers via Riverpod. Clean seams allow extracting integrations into separate packages later without a rewrite.

```
lib/
  core/
    integration_provider.dart   # abstract interface
    token_store.dart            # secure OAuth token R/W
    widget_position_store.dart  # persist panel drag positions (Hive)
  integrations/
    google_classroom/
      classroom_provider.dart   # fetches assignments, exposes TodoItem list
    google_calendar/
      calendar_provider.dart    # fetches today's events, exposes CalendarEvent list
    gmail/
      gmail_provider.dart       # fetches unread count only
    github/
      github_provider.dart      # fetches open PR + issue counts
  panels/
    todo_panel.dart             # Panel 1 UI — consumes ClassroomProvider
    calendar_panel.dart         # Panel 2 UI — consumes CalendarProvider
    misc_panel.dart             # Panel 3 UI — consumes GmailProvider + GithubProvider
  widgets/
    glass_panel.dart            # reusable Liquid Glass container widget
    draggable_panel.dart        # drag + position-save wrapper
  main.dart
```

### IntegrationProvider interface

```dart
abstract class IntegrationProvider<T> {
  Future<T> fetch();
  Duration get refreshInterval;
  String get id;
}
```

---

## Authentication

### Google (Classroom + Calendar + Gmail)
- OAuth 2.0 via browser redirect to `localhost` callback
- Single login flow, three scopes requested together:
  - `https://www.googleapis.com/auth/classroom.coursework.me.readonly`
  - `https://www.googleapis.com/auth/calendar.readonly`
  - `https://mail.google.com/` (readonly for unread count)
- Access token + refresh token stored in `flutter_secure_storage`
- Dio interceptor handles silent token refresh on 401

### GitHub
- Personal Access Token (PAT) — user pastes token in settings UI
- Scopes needed: `repo`, `notifications`
- Stored in `flutter_secure_storage`

---

## Data Refresh Strategy

| Panel | Source | Interval | Notes |
|---|---|---|---|
| Todo | Google Classroom | 15 min | Assignments change infrequently |
| Calendar | Google Calendar | 5 min | Current-event highlight updates every 60s locally |
| Gmail badge | Gmail API | 3 min | Unread count only, no message bodies |
| GitHub badge | GitHub REST API | 3 min | Open PR count + unread notifications count |

---

## Liquid Glass Visual Style

Each panel is a `GlassPanel` widget composed of:

1. **`BackdropFilter`** — Gaussian blur (sigma ~20) on whatever is behind the window (wallpaper, other apps)
2. **Custom GLSL fragment shader** — simulates iOS 26 specular rim highlight and subtle prismatic edge refraction
3. **Gradient fill overlay** — `rgba(255,255,255,0.08)` body + `rgba(255,255,255,0.20)` top 1px border
4. **`window_manager` transparency** — Flutter window is fully transparent; only drawn widgets are visible

Panel shape: `BorderRadius.circular(22)`, subtle drop shadow.

---

## Desktop Window Behavior

- Window spans full screen, transparent background, no title bar
- `window_manager` flags: `alwaysOnBottom: true`, `skipTaskbar: true`, `transparent: true`
- Click-through when mouse is not over a panel (platform channel to toggle `WS_EX_TRANSPARENT` on Windows)
- Panels capture mouse events normally when hovered

---

## V1 Scope

**Ships in v1:**
- 3-panel layout (Todo / Calendar / Misc)
- Liquid Glass panel style
- Google Classroom assignments (due date sorted, overdue highlighted)
- Google Calendar intraday view (current event highlighted)
- Gmail unread badge
- GitHub open PR + notification badge
- Freeform panel drag with persisted positions
- Always-on-desktop transparent window
- Settings screen: connect/disconnect accounts, reposition reset

**Deferred to v2+:**
- Slack integration
- Additional misc integrations (Linear, Notion, etc.)
- Widget resize handles
- Multiple desktop profiles

---

## Error Handling

- Auth failure → panel shows "Reconnect" button, does not crash
- API failure / network offline → show stale cached data with "last updated X ago" label
- Token expired + refresh failed → prompt re-login via notification
- No crash on any provider failure — panels are independent, one failing doesn't affect others

---

## Settings UI

Accessible via system tray icon. Covers:
- Google account connect/disconnect
- GitHub PAT input
- Reset panel positions
- Refresh interval overrides (advanced)
