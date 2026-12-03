# AWTRIX NG Chanukah Native App

A native **Berry** app for **AWTRIX NG** (Ulanzi TC001 / TC002 / ESP32 32×8 & 52×16 LED matrices) that knows which night of Chanukah it is, lights the exact number of candles on an animated golden Hanukkiah, spins a dreidel, and scrolls night-specific Chanukah jokes.

> **[Launch Live Interactive Preview in Browser →](https://gosieg.github.io/awtrix-ng-chanukah/)** (pick any night 1–8, toggle 52×16 / 32×8, and spin the interactive dreidel)

## Previews

| Animated Menorah (Night 8) | Spinning Dreidel & Jokes | Pre-Chanukah Countdown |
| :---: | :---: | :---: |
| ![Menorah](docs/previews/menorah.gif) | ![Dreidel and Jokes](docs/previews/dreidel.gif) | ![Countdown](docs/previews/countdown.gif) |

## Features

- **Night-Aware Calendar (2025–2035, offline):** Automatically calculates which night of Chanukah (1–8) it is based on your clock's local date and configurable candle-lighting hour (default `17:00`), including early-January spillover years.
- **Auto-Hide Off-Season:** Uses `should_show()` to stay out of your clock rotation outside Chanukah, with an optional pre-Chanukah countdown (default 7 days before Night 1).
- **Phase 1 — Animated 9-Branch Hanukkiah:** Lights the Shamash and each night's candles sequentially in traditional right-to-left placement (left-to-right lighting order) with colorful candle wax, flickering flames, and twinkling stars.
- **Phase 2 — Spinning Dreidel & Funny Text:** Transitions to an animated spinning dreidel on the left with rotating, night-specific Chanukah one-liners scrolling across the right.
- **Interactive Dreidel & Controls:** Press **Select** (middle button) to spin the dreidel—tap **Left** / **Right** while it spins to call your lucky letter (**NUN**, **GIMEL**, **HAY**, or **SHIN**) for a `CALLED IT!` celebration! Outside the game, **Left** / **Right** cycle jokes (or toggle Countdown ↔ Menorah scene). The rotary **Knob** stays global.

## Installation

1. Open your AWTRIX NG **Web UI** (`http://<your-clock-ip>`).
2. Go to the **Apps / Scripts** editor and create a new script named `chanukah`.
3. Paste the contents of [`chanukah.be`](chanukah.be) and save.
4. Click the **gear icon (⚙)** next to the **Chanukah** app in the Apps tab to configure:
   - **Candle-lighting hour (24h):** Hour when the next night starts (default `17`).
   - **Countdown days before Night 1:** Show a countdown leading up to Chanukah (default `7`).
   - **Test night (0=auto, 1-8=force):** Force any night `1`–`8` to preview the candles and jokes right away!
   - **Always show (off-season preview):** Keep the app in rotation year-round.
