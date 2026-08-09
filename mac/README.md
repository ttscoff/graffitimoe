# GraffitiMac

Menu-bar accessory for [graffiti.moe](https://graffiti.moe): show a random spray HUD on login, then stay idle in the status bar for spray/wall actions.

## What it does

- **No Dock icon** (`LSUIElement` + `.accessory` activation policy)
- On launch: `GET /random?color=always` → borderless HUD (~5s, click or Esc to dismiss)
- HUD **Flag** reports the spray via `POST /flag` (needs `X-Graffiti-Id` + `GET /csrf` on the server)
- Menu bar:
  - **Show spray** — fetch + HUD again
  - **Spray…** — `WKWebView` window on `/add`
  - **Open graffiti.moe** — opens Safari/default browser
  - **Keep HUD Until Clicked** — skip the 5s auto-dismiss
  - **Open at Login** — `SMAppService` Login Items toggle
  - **Check for Updates…** — Sparkle (also checks automatically on launch)
  - **Quit**

Offline login failures fail quietly (no HUD). Manual **Show spray** shows a short error HUD.

HUD **refresh** (top-right) fetches another spray without using the menu.

## Requirements

- macOS 13+
- Xcode 15+ (Apple Silicon or Intel Mac)

This folder is developed in a Linux CI/agent environment that cannot compile AppKit targets. Build on a Mac.

## Build & run

```bash
cd mac/GraffitiMac
open GraffitiMac.xcodeproj
```

In Xcode: select the **GraffitiMac** scheme → Run.

Or from a Mac terminal:

```bash
cd mac/GraffitiMac
xcodebuild -scheme GraffitiMac -configuration Debug build
```

The built app is under DerivedData (or use Product → Archive for a Release `.app`).

Release / Sparkle publish (Developer ID + notarize + GitHub release):

```bash
./mac/scripts/deploy-sparkle.sh            # patch bump
./mac/scripts/deploy-sparkle.sh 1.1.0 "notes"
```

See root `buildnotes.md` topics **Setup Mac Sparkle Keys**, **Setup Mac Notary Profile**, and **Deploy Mac Sparkle**.

## Updates (Sparkle)

- Feed: `https://github.com/ttscoff/graffitimoe/releases/latest/download/appcast.xml`
- Public EdDSA key is in `Resources/Info.plist` (`SUPublicEDKey`)
- Private key: Keychain account `moe.graffiti.mac` (never commit). Export/import via Sparkle `generate_keys` — see buildnotes.

## Configuration

Base URL defaults to `https://graffiti.moe`. Override with either:

- Environment variable `GRAFFITI_URL`
- UserDefaults key `GRAFFITI_URL` (same string)

## Layout

```text
mac/GraffitiMac/
  GraffitiMac.xcodeproj
  Sources/
    AppDelegate.swift
    Config.swift
    SprayFetcher.swift
    AnsiParser.swift
    HudController.swift
    WallWebWindow.swift
  Resources/
    Info.plist
    Assets.xcassets/
```

## Notes

- Not sandboxed / not App Store oriented (avoids network + Login Item entitlement friction for local use).
- Native compose UI is intentionally out of v1; WebKit `/add` is enough.
