# CLAUDE.md — Wasalni

Instructions for Claude Code (and humans) continuing this project. Read this first, then
`docs/PROGRESS.md` (current state) and `docs/DECISIONS.md` (why things are the way they are).

## What this is

Wasalni: an Android public-transport journey planner for **Grand Tunis only** (Transtu buses,
métro léger 1-6, TGM, SNCFT suburban lines A and E). University project (SUP'COM INDP2 A,
2026-2027). Primary developer: Ahmed Aloulou. A teammate may take over temporarily.

## How to work with the developer

- **Autonomous mode (since 2026-12-07, developer's request):** Claude does the work itself —
  writes code, runs commands, installs dependencies, builds, tests, fixes errors, commits and
  pushes. Do NOT ask the developer to run commands you can run. Report concisely at meaningful
  milestones.
- Ask the developer only for: product decisions, irreversible choices, account/permission
  actions, genuinely blocking problems. Minor technical choices: pick a sensible default,
  record it in `docs/DECISIONS.md`, continue.
- When a meaningful version is ready, give simple test instructions for the developer's phone
  (Samsung Galaxy A23, SM-A235F, Android 14, USB debugging enabled).
- The developer is a beginner and must later present the project: keep code readable and
  commented, and keep docs explaining the architecture. Never claim something works without
  verifying it. Never run destructive commands without explaining and getting approval.
- UI text is **French**. Code identifiers and code comments in English; docs in French.
- Update `docs/PROGRESS.md` (and `docs/DECISIONS.md` for any new decision) and commit after each
  working step.

## Non-negotiable rules

1. **Zero cost**: no paid APIs, hosting, keys or accounts. No backend server.
2. The final APK must run on another phone **without** the developer's PC.
3. **Honesty of data**: never invent routes, stops, schedules or fares. Never present estimated
   durations, old timetables or assumptions as verified/current. Every line shows its route
   provenance and its timing source/date/confidence. Never show "next departure at HH:MM".
4. **No unsourced waiting-time/frequency value** may enter the routing without the developer's
   explicit approval. All parameters live in **one documented configuration file** (sourced vs
   assumption flagged), never hardcoded across the app. Approved values: `docs/DECISIONS.md` D8.
5. Économique profile = fewest boardings as a rough heuristic only. Do not claim one ticket per
   boarding; fares/ticketing are not implemented.
6. Describe the router as **"frequency-based routing inspired by RAPTOR"**, not as a scheduled
   timetable planner.
7. RFR line D is excluded from routing (W5).

## Architecture

```
PC (one-time):  data/raw/* ──► tool/build_network.dart ──► assets/network.json, assets/places.json
Phone (APK):    UI (Flutter) ─► search (offline) / map picking ─► planner (on-device) ─► results + map
```

- Flutter + `flutter_map` (OSM tiles, internet required for the background only).
- Offline search over places.json (normalisation + prefix/substring + edit distance).
- Map picking of arbitrary points → nearby stops via spatial grid → straight-line walking estimate.
- Frequency-based RAPTOR-style rounds; profiles Rapide / Économique / Confortable.

## Environment

- Windows 11, PowerShell. Project path `C:\wasalni` (must stay ASCII, no spaces — Android/Gradle
  fails on non-ASCII paths).
- Git 2.56.1. GitHub remote: `https://github.com/AloulouAhmed/Wasalni.git` (private).
- Flutter 3.50.2 / Dart 3.14.2 at `C:\dev\flutter` (git clone, stable channel), `C:\dev\flutter\bin` on user PATH.
- Android Studio + SDK at `%LOCALAPPDATA%\Android\Sdk` (platform 37, build-tools 36, cmdline-tools). Emulator id `Medium_Phone_API_37.0`. Flutter desktop/web targets disabled (`flutter config`), Android only.

## Commands

New machine / new teammate: follow `docs/SETUP_DEVELOPPEUR.md` (paths and device id below are
the primary developer's; adapt them). Details in `docs/BUILD.md`. In Git Bash first: `export PATH="$PATH:/c/dev/flutter/bin"`.

- Check: `flutter analyze` · Tests: `flutter test` (must stay green)
- Run on phone: `flutter run -d R58T319L43F --no-resident` (non-interactive)
- CLI planner: `dart run tool/plan_cli.dart "Ariana" "Ben Arous" 08:00 rapide`
- Rebuild data: `dart run tool/build_network.dart` (optional `dart run tool/fetch_osm.dart` first)
- Release APK: `flutter build apk --release` → `build/app/outputs/flutter-apk/app-release.apk`;
  copy to `dist/Wasalni-<version>.apk` (gitignored). Signed with `android/key.properties` +
  `android/app/wasalni-release.jks` (local only, never commit); falls back to the debug key.
- adb: `%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe`; UI can be checked with
  `adb exec-out screencap -p > shot.png` and `adb shell input tap X Y`.

## Status (2026-12-07)

Version 1.1.0: UI redesign (map-first, design system in `lib/ui/style.dart` + `lib/ui/widgets/common.dart`,
see `docs/DESIGN.md`), portrait only. Release APK verified on the Samsung A23.
Code map and screens: `docs/ARCHITECTURE.md`. Remaining items: `docs/PROGRESS.md`.
Reproducibility verified from a fresh clone (`docs/SETUP_DEVELOPPEUR.md`). MobSF static analysis
of the 1.1.0 APK (74/100, no fix applied yet): `docs/SECURITE_MOBSF.md`, `deliverables/`.
