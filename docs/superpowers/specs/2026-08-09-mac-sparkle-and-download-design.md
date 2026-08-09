# Mac Sparkle updates + site download — Design

**Date:** 2026-08-09  
**Status:** Approved for planning  
**Scope:** Sparkle 2 for GraffitiMac (GitHub Releases), unique EdDSA keys, menu + launch update checks, `/add` Mac App overlay linking to the latest GitHub zip, and buildnotes deploy automation

## Goal

Ship GraffitiMac with Sparkle updates hosted on GitHub Releases, maximize deploy automation, and let visitors download the app from graffiti.moe via an overlay that points at the latest GitHub release zip.

## Decisions

- **Hosting:** GitHub Releases for Sparkle feed assets and the public download (no S3/CloudFront, no Dreamhost Mac zip).
- **Keys:** Unique EdDSA keypair for GraffitiMac (do not reuse Marked or other apps).
- **Signing:** Developer ID Application + notarization for release builds (already available).
- **Download URL:** `https://github.com/ttscoff/graffitimoe/releases/latest/download/GraffitiMac.zip` (stable asset name per release).

## Sparkle (app)

- Add Sparkle 2 via Swift Package Manager.
- Use `SPUStandardUpdaterController` (or equivalent) so updates check automatically on launch.
- Status menu item **Check for Updates…** triggers a manual check (same updater).
- Info.plist (or build settings):
  - `SUFeedURL` — stable appcast URL on this repo (raw or GitHub Pages; enclosure URLs point at release asset zips).
  - `SUPublicEDKey` — public half of the GraffitiMac-only EdDSA key.
- Private EdDSA key never committed; store in Keychain / local path outside the repo / CI secret for automated signing.
- First-time setup: run Sparkle `generate_keys`, embed public key, document private-key location in buildnotes (not in git).

## Release + appcast

- Each release publishes at least `GraffitiMac.zip` (stable name for `/latest/download/…`).
- Optionally also attach a versioned archive (`GraffitiMac-x.y.z.zip`) if useful for history; appcast enclosures must match uploaded assets.
- Generate/update `appcast.xml` with Sparkle `generate_appcast` / `sign_update` using the private EdDSA key.
- Host the appcast at a **stable URL** the shipped app already knows (e.g. committed `appcast.xml` on `main` updated each release, or GitHub Pages). Enclosure `url` attributes must be the GitHub release asset URLs.
- Prefer maximum automation in a single Howzit topic rather than manual multi-step releases.

## Deploy Mac Sparkle (buildnotes)

Document and implement a **Deploy Mac Sparkle** topic that, as far as practical in one scripted flow:

1. Archive / Release build of GraffitiMac with Developer ID.
2. Notarize (and staple) the app.
3. Zip as `GraffitiMac.zip` (and versioned name if used).
4. Sign update / regenerate appcast with EdDSA private key.
5. Create/update GitHub release via `gh` with zip (+ appcast if not committed separately).
6. If appcast lives in-repo, commit/push the updated `appcast.xml`.

Also document: key generation, where secrets live, version bump (`MARKETING_VERSION` / `CURRENT_PROJECT_VERSION`), and verification (feed URL, download URL, manual Check for Updates).

Expand/refresh `buildnotes.md` for Mac layout and include a **Cursor Commands (command)** topic per the project’s Howzit conventions.

## Site: Mac App overlay

- On `/add`, add a **Mac App** control (near CLI / house-rules area; keep the page’s terminal tone).
- Click opens a lightweight overlay (new pattern): short description of the menu-bar spray app + primary **Download GraffitiMac** button.
- Button `href`: `https://github.com/ttscoff/graffitimoe/releases/latest/download/GraffitiMac.zip`.
- Close via backdrop, Escape, and an explicit close control.
- No Dreamhost binary; if the release asset is missing, GitHub returns 404 (acceptable until first release).

## Out of scope

- S3 / CloudFront / `updates.graffiti.moe`
- Dreamhost-hosted `GraffitiMac.zip`
- App Store distribution
- Delta updates (nice-to-have later; `generate_appcast` can add later)
- GitHub Actions CI notarization (optional follow-up; local Howzit automation is the first target)

## Acceptance

- GraffitiMac checks for updates on launch and via **Check for Updates…**.
- Unique EdDSA public key embedded; updates verify against GitHub-hosted appcast/assets.
- **Deploy Mac Sparkle** (or documented script) produces a notarized zip, updates appcast, and publishes a GitHub release with `GraffitiMac.zip`.
- `/add` **Mac App** opens overlay; **Download GraffitiMac** hits the GitHub latest zip URL.
- `buildnotes.md` documents structure, keygen, and the deploy topic; Cursor Commands topic present.
