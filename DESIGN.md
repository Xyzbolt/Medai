# MedAI — Design

A short guide to the visual language and structure of the MedAI template.

## Principles

- **Chat-centric.** The assistant is the point of the app. Chat sits in the
  middle page and the app opens on it.
- **Minimal.** No navigation bar, no gradients, no boxes where a rule will do.
  Whitespace and typography carry the layout.
- **Moody.** A dark, low-saturation palette with one muted accent.
- **Adjustable.** Every shape and type decision flows from one preset, so the
  whole app can be re-skinned from a single place.

## Navigation

There is no navigation bar. Three full-screen pages are moved through by
horizontal swipe:

```
Analytics  ←  Chat  →  Reminders
             (start)
```

A single row of three quiet dots is the only affordance; the active dot uses
the primary colour. Chat is centred and is the initial page, so it is reachable
by swiping in either direction.

The chat page keeps its centered chatbox at the top with a circular enter
button beneath it, and shows the running conversation below. There is no header
and no send icon inside the field.

Other than the one-time Gemini API key prompt on startup, there is no
onboarding form — the app opens directly on the shell. The key can be replaced
or removed at any time from the key button beside the chat box.

Analytics is fed from the locally stored data: headline numbers for the day,
a seven-day calorie trend, generated insights, and a **History** section whose
rows open a full-screen meal detail page (macros, items and notes). Reminders
also carries the **Sleep** and **Habits** elements.

## Adjustable design system

All visual tokens live in `lib/design/app_design.dart`. The active preset is
`AppDesign.instance.config`, and changing it rebuilds the theme app-wide:

```dart
// Moody dark + flat (current default)
AppDesign.instance.use(AppDesignConfig.flat);

// Every value is a token — e.g. lighten it and soften corners:
AppDesign.instance.use(
  AppDesignConfig.flat.copyWith(
    brightness: Brightness.light,
    primary: const Color(0xFF0E9F88),
    radiusMd: 12,
    shadows: [BoxShadow(color: Colors.black12, blurRadius: 24)],
  ),
);
```

Widgets never hard-code corners or shadows. They read shape tokens from the
theme (`context.tokens`) and colours from the `ColorScheme`. Because the preset
drives `ThemeData`, a single call re-skins every screen.

## Colour

Dark, muted, calm. Brand colours come from the preset; neutrals are fixed.

| Token | Value | Use |
| --- | --- | --- |
| `primary` | `#7FAE9F` | Muted sage-teal — actions, chart bars |
| `accent` | `#9E8CC9` | Dusty violet — AI highlights |
| `background` | `#0E1114` | App background |
| `surface` | `#14181D` | Cards |
| `surfaceMuted` | `#1C2228` | Inputs, chatbox |
| `textPrimary` | `#E6EAED` | Headings, body |
| `textSecondary` | `#98A2AB` | Supporting text |
| `textMuted` | `#5E6873` | Captions, inactive |
| `border` | `#242B32` | Hairline rules |
| `success` / `warning` / `danger` | `#7FB08A` / `#D2A868` / `#C97B74` | Status |

## Typography

- **Play** — display, headline and title styles.
- **Roboto** — body copy, labels, inputs.

Fonts load via `google_fonts`. Scale (from `AppTypography`):

| Style | Size / weight |
| --- | --- |
| `displaySmall` | 30 / 700 |
| `headlineMedium` | 24 / 700 |
| `headlineSmall` | 20 / 600 |
| `titleLarge` | 18 / 600 |
| `titleMedium` | 15.5 / 500 |
| `bodyLarge` | 16 |
| `bodyMedium` | 14 |
| `bodySmall` | 12.5 |
| `labelLarge` | 14 / 500 |

## Spacing

4pt grid: `xs 4 · sm 8 · md 12 · lg 16 · xl 24 · xxl 32 · xxxl 48`.
Page padding is `22` horizontal, `24` vertical.

## Shape

Radii and shadows are tokens. The default preset sets all radii to `0` and the
shadow list to empty — the flat, square look. Enable them via the preset, never
per-widget.

## Structure

```
lib/
  design/     app_design.dart (tokens + theme + preset), app_components.dart
  models/     user_profile.dart, meal_entry.dart, sleep_entry.dart, habit.dart
  state/      app_state.dart, app_scope.dart
  services/   database_service.dart, chatbot_service.dart, notification_service.dart
  screens/    home_shell, chat_screen, analytics_screen,
              reminders_screen, meal_detail_screen
```

## Data & AI

- **Isar** holds everything on device: `MealEntry` (+ embedded `MealItem`),
  `UserProfile`, `SleepEntry`, `Habit`, `WaterEntry`, `Reminder`, `TipEntry`,
  `Memory` and `LocationReminder`. `DatabaseService` is the single entry point
  and exposes CRUD plus a plain-map `snapshot()` for the assistant.
- `AppState` loads from the database at startup and mirrors every change back,
  then notifies the UI. When Isar is unavailable (widget tests) it falls back to
  in-memory defaults instead of throwing.
- `AiService` (`chatbot_service.dart`) calls the Gemini `generateContent` REST
  API directly with tools (`get_data`, `get_data_range`, `add_meal`, `edit_meal`,
  `delete_meal`, `log_sleep`, `clear_sleep`, `log_water`, `add_habit`,
  `toggle_habit`, `edit_habit`, `delete_habit`, `add_reminder`, `edit_reminder`,
  `delete_reminder`, `add_location_reminder`, `delete_location_reminder`,
  `update_profile`, `remember`, `forget`, `refresh_tip`). Every tool reads or
  writes Isar, and after a write the app refreshes — so the user can manage all
  their data just by chatting.
- The system prompt makes the assistant conversational and willing to give
  direct, practical advice, but keeps safety guardrails: it does not diagnose,
  points to a professional for symptoms/medication, directs emergencies to local
  services and mental-health crises to crisis support, and refuses unsafe
  dieting or substance advice.
- The assistant keeps a **knowledge base**: durable facts the user mentions
  (allergies, conditions, preferences, goals) are saved as `Memory` rows via the
  `remember` tool (`forget` removes them) and included in the `snapshot()` sent
  with every request, so the AI keeps context across conversations.
- It keeps the raw JSON turns rather than using the deprecated
  `google_generative_ai` package, because Gemini 3 attaches a
  `thoughtSignature` to function-call parts that must be echoed back exactly;
  the SDK drops it and tool calls fail. Replaying the untouched parts preserves
  the signature.
- A third Analytics insight, "Tip of the day", is generated once per day
  (`AiService.generateTip`, no tools) and cached in `TipEntry` so it is only
  requested once. It can be regenerated (`refresh_tip` via chat, or the refresh
  icon on the card; `AppState.refreshDailyTip` clears the cache then regenerates).
- The AI model and API key are constants at the top of `chatbot_service.dart`.
- For a developer's map of the code, state and data flow, see `structure.md`.

## Notifications

`NotificationService` wraps `flutter_local_notifications`, initialises the
`timezone` database with the device zone, and supports both immediate
notifications and daily repeating reminders (`scheduleDaily`). Reminders are
stored in Isar so they survive restarts, and `AppState.rescheduleReminders()`
re-arms them at startup. Android needs the `POST_NOTIFICATIONS` and
`RECEIVE_BOOT_COMPLETED` permissions, the scheduled/boot receivers in the
manifest, and core-library desugaring (all configured in `android/`).

## Location reminders

`LocationReminderService` (backed by `geolocator`) watches the device location
and fires a notification once the user has stayed within a place's radius for
its dwell time (e.g. "15 minutes at the café"). Places (`LocationReminder`) are
stored in Isar with a name, coordinates, radius and dwell minutes, and can be
toggled or deleted from the Reminders page. The watch runs through a foreground
location service so Android keeps it prioritised while the app process is
alive; true OS-kill background delivery would need a dedicated background
service. Android needs the coarse/fine/background location and foreground
service permissions declared in the manifest.

Picking a place uses a real map (`LocationPickerScreen`): OpenStreetMap raster
tiles via `flutter_map` (free, no API key), tap-to-drop a pin, a translucent
circle drawn in true metres so the radius is visible, and an address search via
the on-device `geocoding` plugin. The AI can also create location reminders by
name (`add_location_reminder` resolves the address to coordinates).
