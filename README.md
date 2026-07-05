# Network Chess

A fully offline chess app. Play against the computer, or against a friend
nearby over **Wi-Fi (LAN)** or **Bluetooth** — no internet or account needed.

Styled with the **StarChart** design system (space theme): deep-space
gradients, nebula-purple interactive elements, star-yellow CTAs, pill
buttons with glows, and the Space Grotesk / DM Sans / Space Mono type
stack (bundled in `assets/fonts`, so the app stays offline). Design tokens
live in `lib/theme/starchart_theme.dart`; board themes (Nebula, Cosmic,
Starlight, Aurora) and piece sets (Classic, Outline, Neo, Merida) in
`lib/widgets/game_board.dart`. Dark is the default; Light/System are in
Settings.

App flow (per the design): splash → home (Play with Bot / Host / Join /
Online-coming-soon tiles + profile bar) → per-mode setup screens. Games
show a move-history strip, captured material with advantage, and — in
multiplayer — optional per-player clocks (None/5/10/15 min, chosen by the
host, lose-on-time). Profile (name + avatar), app theme, board theme and
piece set live in Settings (`lib/state/app_settings.dart`).

## Features

- **Play vs computer** with three difficulty levels (Easy / Medium / Hard),
  powered by the [bishop](https://pub.dev/packages/bishop) engine running in a
  background isolate so the UI never freezes.
- **Play vs a friend over Wi-Fi** — works on Android, Linux, Windows and
  macOS. Both devices must be on the same network (a phone hotspot works
  too). Hosts are discovered automatically via UDP broadcast; moves travel
  over a local TCP socket.
- **Play vs a friend over Bluetooth** — Android only, using Google's Nearby
  Connections API (Bluetooth + Wi-Fi Direct, no router needed).
- Board themes, piece color choice, undo (vs computer), resign and
  game-over detection (checkmate, stalemate, draws).

## How to play with a friend

1. Player A taps **Host Game**, picks Wi-Fi or Bluetooth, and taps
   **Start Hosting**.
2. Player B taps the link icon (top-right) to open **Join Game**, picks the
   same connection type, and taps the host's name when it appears.
3. The host plays the color chosen on the home screen; the joiner gets the
   other color.

For Bluetooth games, both devices need Bluetooth **and Location** turned on
(an Android requirement for Nearby Connections).

## Project layout

```
lib/
  engine/chess_ai.dart        AI move search (runs via compute/isolate)
  network/protocol.dart       JSON wire protocol shared by both transports
  network/game_connection.dart Transport-agnostic connection interface
  network/lan.dart            UDP discovery + TCP transport (all platforms)
  network/nearby.dart         Nearby Connections transport (Android)
  pages/home_page.dart        Settings + entry points
  pages/game_page.dart        Play vs computer
  pages/hosting_page.dart     Host a nearby game
  pages/joining_page.dart     Find and join a nearby game
  pages/multiplayer_game_page.dart  The networked board
```

## Building

Requires **Flutter 3.44+ (stable)** — run `flutter upgrade` if you're older.

```
flutter pub get
flutter run            # Android device/emulator or desktop
flutter test           # protocol + smoke tests
```

Notes:
- The Android project uses the modern Gradle setup: Kotlin DSL build files,
  plugins-block Flutter Gradle Plugin, AGP 8.9, Kotlin 2.1, Gradle 8.12,
  Java 17.
- The iOS, macOS, Windows, Linux and web runner folders still contain older
  (but working) templates. To regenerate any of them from the current Flutter
  templates, delete the folder and run, for example:
  `rm -rf linux && flutter create --platforms=linux .`
- Android: Bluetooth play requires the runtime permissions the app asks for
  on first use. Wi-Fi play needs no permissions beyond internet/network.
- Desktop (Linux/Windows/macOS): Wi-Fi play only; the Bluetooth option is
  hidden automatically. Your OS firewall must allow the app to open a local
  port (UDP 35291 for discovery).
- The two multiplayer transports share one protocol, so any future
  transport (e.g. internet play) only needs a new `GameConnection`
  implementation.
