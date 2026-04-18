## Setup

### 1) Install dependencies

From `c:\dev\Falah`:

```powershell
flutter pub get
```

### 2) Android (Pixel 8 API 34)

- Open Android Studio → Device Manager
- Create / start an emulator:
  - Device: **Pixel 8**
  - System image: **API 34**

Then run:

```powershell
flutter devices
flutter run
```

### 3) iOS

**On a Mac (local run):**

```bash
flutter devices
flutter run -d "iPhone 15"
```

**Without a Mac (testing builds / TestFlight):** use **Codemagic** and the repo-root `codemagic.yaml`. Full steps: [IOS_CODEMAGIC.md](./IOS_CODEMAGIC.md).

### 4) Environment variables

Flutter does **not** automatically read `.env`. Copy `.env.example` to `.env` locally (`.env` is gitignored) or pass secrets with `--dart-define` (never commit real keys):

```powershell
flutter run `
  --dart-define=SUPABASE_URL="https://YOUR-PROJECT.supabase.co" `
  --dart-define=SUPABASE_ANON_KEY="YOUR_SUPABASE_ANON_KEY" `
  --dart-define=AI_BASE_URL="https://api.openai.com/v1" `
  --dart-define=AI_API_KEY="YOUR_AI_API_KEY"
```

### 5) Supabase schema

Apply `supabase/schema.sql` in the Supabase SQL editor.

