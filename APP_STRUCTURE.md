# Network Chess — App Structure & Design Reference

A fully offline Flutter chess app (Android + Linux/Windows/macOS desktop).
Play vs computer, or vs a friend nearby over Wi-Fi (LAN) or Bluetooth.
Material 3, dynamic color, light + dark themes.

## Tech & theming

- Flutter 3.44, Material 3 (`useMaterial3: true`)
- Color: `DynamicColorBuilder` (system palette when available), fallback
  `ColorScheme.fromSeed` — blue seed (light), teal seed (dark), `ThemeMode.system`
- Type/components: default M3 text styles; FilledButton → FilledButton.tonal →
  OutlinedButton hierarchy; `SegmentedButton`, `ChoiceChip`, `Card`, `AlertDialog`
- Breakpoints: game screens switch layout at **720px** width; home at **840px**;
  content columns capped at max-width 480–960px and centered
- Board: always square, sized to `min(width, height)` of its area, max 720px,
  rounded 16px corners + soft drop shadow

## Navigation map

```
HomePage
 ├─ Play Computer ──► GamePage            (vs AI)
 ├─ Host Game ──────► HostingPage ───────► MultiplayerGamePage (as host)
 └─ Join Game ──────► JoiningPage ───────► MultiplayerGamePage (as joiner)
```
All game screens confirm before leaving (PopScope + dialog).

## Screens

### 1. HomePage (`lib/pages/home_page.dart`)
- AppBar: "Network Chess", primaryContainer background
- Hero header: circular avatar with ♞ glyph, app name (headlineMedium bold),
  tagline "Fully offline — play the computer, or friends nearby."
- **Play card**: 3 stacked 56px buttons — Play Computer (Filled, robot icon),
  Host Game (Tonal, wifi-tethering icon), Join Game (Outlined, person-search
  icon) + small hint text about offline multiplayer
- **Settings card**: Difficulty (SegmentedButton: Easy/Medium/Hard),
  Your pieces (SegmentedButton: White/Black), Board theme (ChoiceChips with
  two-tone color swatch avatars: Brown, Blue Grey, Dart, Pink)
- Layout: cards side-by-side ≥840px, stacked (play first) below

### 2. GamePage — vs computer (`lib/pages/game_page.dart`)
- AppBar title: "Computer · <difficulty>"
- Wide (≥720px): board left (expanded) + 300px side panel card:
  title, "You play White/Black", live status row ("Your turn" /
  "Computer is thinking…" with spinner), then Undo move (Tonal),
  Flip board (Outlined), New game (Outlined)
- Narrow: 3px LinearProgressIndicator while AI thinks + status strip
  (icon + text) above board; bottom actions bar: Undo / Flip / New (text buttons)
- Dialogs: game over (You won! / You lost / Draw → Leave | Play again),
  leave confirmation (red warning icon)

### 3. MultiplayerGamePage (`lib/pages/multiplayer_game_page.dart`)
- AppBar title: "vs <opponent name>"
- Same wide/narrow split as GamePage; side panel shows opponent name,
  color chip (White/Black with dot avatar), turn status
  ("Your turn" / "<name>'s turn"), Resign button (flag icon)
- Dialogs: game over / opponent resigned / opponent left / connection lost
  (View board | Leave), leave confirmation ("forfeits the game")

### 4. HostingPage (`lib/pages/hosting_page.dart`)
- Two states:
  - **Setup**: centered card (max 480px) — name TextField, connection
    SegmentedButton (Wi-Fi/Bluetooth; Bluetooth only on Android),
    "You will play as …" note, error text slot, 56px "Start Hosting" button
  - **Waiting**: centered animated dot-circle loader ("ColorLoader"),
    "Waiting for a friend to join…", context hint, Cancel
- On connect → replaces itself with MultiplayerGamePage

### 5. JoiningPage (`lib/pages/joining_page.dart`)
- Centered column (max 560px): Wi-Fi/Bluetooth SegmentedButton (Android),
  "Searching…" row with small spinner, error slot
- Host list: Cards with avatar (person, primaryContainer circle), host name,
  subtitle (IP address or "Bluetooth / Nearby"), play arrow — tap to join
- Empty state: centered helper text; **Connecting** state: loader + "Connecting…"
- On start message from host → replaces itself with MultiplayerGamePage

## Shared widgets (`lib/widgets/`)

- `game_board.dart` — `GameBoard` (adaptive square board, squares-package
  BoardController inside; merida piece set; dot/corner move markers;
  250ms easeInOut piece animation), `BoardThemeSwatch` (two-tone preview),
  `kBoardThemes`/`kBoardThemeNames`
- `sliding_segmented.dart` — `SlidingSegmentedControl`: M3 SegmentedButton
  wrapper, API = map of value→label + selected + onChanged
- `loading_animation.dart` — `ColorLoader`: rotating ring of 8 colored dots
  with elastic radius pulse (used on waiting/connecting states)

## Non-UI layers (context for flows, don't restyle)

- `lib/engine/chess_ai.dart` — AI search in a background isolate; difficulty
  = Easy (random+captures), Medium/Hard (engine depth/time)
- `lib/network/` — `protocol.dart` (JSON messages: start/move/resign/bye),
  `game_connection.dart` (abstract connection + buffering),
  `lan.dart` (UDP discovery + TCP), `nearby.dart` (Android Bluetooth/Nearby)

## Key user flows

1. **Quick AI game**: Home → set difficulty/pieces/theme → Play Computer →
   board → game-over dialog → Play again or Leave
2. **Host**: Home → Host Game → enter name, pick transport → Start Hosting →
   waiting spinner → friend joins → board appears (host's chosen color)
3. **Join**: Home → Join Game → pick transport → tap a host card →
   Connecting → board appears (opposite color)
4. **Interruptions**: opponent leaves / connection drops → dialog with
   View board / Leave; back button always confirm-guarded mid-game

## Current states to design for

Per screen: default, wide-desktop, narrow-phone, dark mode, thinking/waiting,
error (permissions denied, connection failed, host gone), empty (no hosts
found), game-over variants (win / loss / draw / resign / disconnect).
