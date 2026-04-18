# Falah (Flutter MVP)

Calendar-first, Salah-centered daily planning built around the **5–4–5** method:

- **5 goals**
- **4-step morning routine**
- **5 daily tasks** (AI-assisted later)

## Requirements

- Flutter (stable) `>= 3.38`
- Android Studio + **Pixel 8 API 34** emulator OR a real Android device
- Xcode for iOS simulator / real devices (on macOS)

See also: `docs/SETUP.md`

## Run (Android)

From `c:\dev\Falah`:

```powershell
flutter pub get
flutter run -d emulator-5554
```

If you want Supabase + AI config:

```powershell
flutter run -d emulator-5554 `
  --dart-define=SUPABASE_URL="https://YOUR-PROJECT.supabase.co" `
  --dart-define=SUPABASE_ANON_KEY="YOUR_SUPABASE_ANON_KEY" `
  --dart-define=AI_BASE_URL="https://your-ai-api.example.com" `
  --dart-define=AI_API_KEY="YOUR_AI_API_KEY"
```

## Run (iOS)

On macOS:

```bash
flutter pub get
flutter run -d "iPhone 15"
```

Add the same `--dart-define=...` flags if you’re enabling Supabase/AI.

## Supabase

- **Schema**: `supabase/schema.sql`
- **Auth**: uses Supabase Auth (`auth.users`) as the user table.

This MVP currently works offline-first (local storage). Supabase is initialized if
`SUPABASE_URL` and `SUPABASE_ANON_KEY` are provided via `--dart-define`.

## Project structure

```
lib/
  core/
  features/
    calendar/
    goals/
    routine/
    prayer/
    quran/
    dhikr/
    ai/
    shared/
  shared/
    models/
    services/
    widgets/
```

## Notes

- **Calendar-first**: Day timeline blocks are the primary planning system.
- **Checklist**: Derived from tasks inside calendar blocks.
- **Prayer blocks**: Locked blocks generated from your configured adhan times.

