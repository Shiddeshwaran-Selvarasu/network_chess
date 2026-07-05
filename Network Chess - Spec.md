# Network Chess — Design & Behavior Spec

A cosmic-themed chess app. Play a bot or a friend over the local network. This document lists every screen, element, condition, and rule present in the final design so it can be rebuilt faithfully.

---

## 1. App boot flow

The app has three boot states before the main UI: `splash → intro → done`.

### 1.1 Splash screen
- Shows on launch and **fills the entire screen height** (not half).
- Centered vertically & horizontally: app logo (♞ knight glyph in a purple gradient rounded square, gold star color glyph, soft glow, gentle float animation), the name **"Network Chess"**, the tagline **"PLAY ACROSS THE COSMOS"**, and a loading spinner below.
- **Auto-advances to the intro screen after ~2.3 seconds.**

### 1.2 Intro / welcome screen
- Also **fills the full screen height**.
- Centered content: floating logo, heading **"Welcome"**, a one-line description ("A cosmic chess arena — play the engine or challenge a friend on your local network.").
- Three feature rows (icon + title + subtitle):
  - **Play the bot** — "Three difficulty levels, offline"
  - **Host & join** — "Over Wi-Fi or Bluetooth"
  - **Make it yours** — "Boards, pieces & your profile"
- A **"Get started"** primary button. Tapping it opens the profile popup (below).

### 1.3 First-run profile popup
- A modal dialog over a blurred/dimmed backdrop, with a pop-in animation.
- Contents:
  - A large avatar preview showing the currently selected icon.
  - Title **"Create your profile"** + subtitle "Pick an avatar and a name to get started."
  - **Avatar** section: a grid of selectable emoji/glyph avatars; the selected one is highlighted (nebula fill, glow).
  - **Display name** section: a text input (max 16 chars, placeholder "Your name").
  - **"Enter the arena"** button.
- **Condition:** the button is **disabled until a non-empty name is entered.**
- On save: boot state becomes `done`, popup closes, and the user lands on the **home** screen.

> Note: in this mockup the splash/intro replays on each reload (not persisted). If you want it to only appear on genuine first launch, persist a flag (e.g. in localStorage) and skip to `done` when it exists.

---

## 2. Home screen

### 2.1 Layout & spacing
- **Generous top padding above the logo** so the header isn't congested (roughly 72px desktop / 90px mobile — reduced ~30% from an earlier larger value).
- Centered column, constrained to a max width (~900px on desktop) so it doesn't sprawl.
- Header: floating logo, app name.

### 2.2 Game options menu (the mode tiles)
- Grid of mode tiles: **Bot**, **Host**, **Join**, **Online (Coming soon)**, etc.
- **Width increased** substantially versus the original narrow menu — the menu is wide (~900px cap on desktop) but is capped so it **never exceeds ~85% of available width**. Side padding reduced so the tiles themselves read larger.

### 2.3 Profile bar (bottom of home)
- Replaces the old floating gear/settings button. Sits at the bottom of the home content.
- **No card background** — content only: the user's avatar icon, their display name, a secondary line ("Profile · themes · settings"), and a ⚙ gear glyph on the right.
- Slight hover lift / opacity change.
- Tapping it opens **Settings**.

---

## 3. In-game board screen

### 3.1 Player rows (above & below the board)
- Show each player's avatar + name + info.
- **No card background** on these rows — content only. The player whose turn it is gets a subtle ring/border (nebula color); otherwise transparent.

### 3.2 Move history bar (the horizontal strip)
- Horizontally scrolling list of move tokens.
- **Centering rule:** the currently selected/viewed move is scrolled to the **center** of the strip (falls back to as close to center as possible at the ends).
- The selected move token has a filled nebula highlight and white text.

### 3.3 Move rendering — glyphs & sizing
- Each move renders the piece as a **chess glyph** (♞ ♝ ♜ ♛ ♚) followed by the destination coordinate text.
- **The piece glyph is larger than the coordinate text.**

### 3.4 Move color coding (yellow / blue by consequence)
Consequential moves = **captures (contain "x"), checks (`+`), or checkmate (`#`)**. These tint the **entire history entry** (glyph + text + marker):
- **Blue** (info color) when the move **favors the current user** — i.e. the user's own side made the capture/check (the opponent is affected negatively).
- **Yellow** (star color) when the move **hurts the current user** — i.e. the opponent made the capture/check against the user.
- Quiet (non-consequential) moves stay the neutral/default text color.
- The **selected** move overrides to white text on its highlight.
- Check/mate also shows a small marker dot/square: circle for check (`+`), rounded square for mate (`#`), in the same yellow/blue logic, with a glow.

> The tint is decided by comparing the move's mover to the current user's color (`myColor`): mover === myColor → blue (good for user); else → yellow (bad for user).

---

## 4. Theming & visual system
- Dark cosmic theme (deep indigo/near-black background) with a light theme variant supported.
- Accent colors: **nebula** (purple) for primary/selection, **star** = gold/yellow, **info** = blue.
- Fonts: Space Grotesk (display/headings), DM Sans (body), Space Mono (monospace, used for move tokens & timers).
- Logo uses a purple gradient rounded square with the ♞ glyph and a soft glow + float animation.
- Soft glows (`glowN`), translucent surfaces w/ backdrop blur used on modals/tiles (but explicitly **removed** from the profile rows/bar per section 2.3 & 3.1).

---

## 5. Summary of the explicit conditions requested
1. Splash screen auto-advances (~2.3s) and fills the full screen.
2. Intro screen fills the full screen; "Get started" opens the profile popup.
3. Profile popup collects **name + avatar** on first open; **save disabled until name is non-empty**.
4. History markers use **yellow/blue based on the current user** (favors user = blue, hurts user = yellow), applied to icon + text of the whole entry.
5. History **piece glyphs are larger than the text**.
6. Home has **extra top padding** above the logo (later tuned down ~30% from the doubled value).
7. Settings moved out of a floating gear into a **bottom profile bar** showing avatar + name (no card background).
8. Game options menu **widened** but **capped at ~85%** of available width.
9. Selected move is **centered** in the history strip.
10. **Card backgrounds removed** from the player rows above/below the board and from the home profile bar — content only.
