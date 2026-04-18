# iOS builds without a Mac (Codemagic)

Use this when you develop on Windows (or Linux) but want a signed **IPA** for your **iPhone** / **TestFlight** testing.

## What you need

1. **Apple Developer Program** membership (paid) — required for real-device signing and TestFlight.
2. A **Codemagic** account: [codemagic.io](https://codemagic.io) (free tier includes some build minutes).
3. Your app source in **Git** (GitHub/GitLab/Bitbucket) so Codemagic can clone it.

## One-time setup

### 1) App Store Connect API key

1. In [App Store Connect](https://appstoreconnect.apple.com) → **Users and Access** → **Integrations** → **App Store Connect API**.
2. Generate a key with **App Manager** (or Admin) access.
3. Download the `.p8` file once and note **Issuer ID** and **Key ID**.

### 2) Connect Apple in Codemagic

1. Codemagic → **Teams** → **Team integrations** → **Developer Portal** / **App Store Connect**.
2. Add the API key (same name you will use in `codemagic.yaml`, e.g. `codemagic`).
3. If the integration name is not `codemagic`, edit `integrations.app_store_connect` in `codemagic.yaml` to match.

### 3) Automatic signing variables

Codemagic’s **automatic iOS signing** also uses a **certificate private key** variable (e.g. `CERTIFICATE_PRIVATE_KEY`) in some setups. Follow the current guide:

- [Signing iOS apps using codemagic.yaml](https://docs.codemagic.io/code-signing-yaml/signing-ios)

Complete their checklist until a workflow build produces a **signed IPA**.

### 4) Bundle ID

The project uses **`com.example.falah`**. For a real TestFlight app, register this **App ID** in the Apple Developer portal and create an **app record** in App Store Connect with the same bundle ID (or change the bundle ID in Xcode project + `codemagic.yaml` consistently).

### 5) Add the app in Codemagic

1. **Add application** → pick your Git repo.
2. Codemagic detects **`codemagic.yaml`** in the repo root.
3. Run workflow **iOS IPA (testing / TestFlight)** from the UI.

## After the build

- **Artifacts**: Download the **IPA** from the build page (good for local tools or distribution pipelines).
- **TestFlight**: Enable **publishing** in `codemagic.yaml` (`publishing.app_store_connect`) once App Store Connect is configured and the first metadata requirements are met; then installs come from the **TestFlight** app on iPhone.

## Local config (Supabase, AI, etc.)

Pass secrets as Codemagic **environment variables** and add `--dart-define=KEY=value` to the `flutter build ipa` script in `codemagic.yaml` if your app needs them at compile time (same idea as `docs/SETUP.md` on your PC).
