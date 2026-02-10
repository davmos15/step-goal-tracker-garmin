# Step Goal Tracker — Garmin Connect IQ Widget

A Garmin Connect IQ widget that tracks daily, monthly, or yearly step count goals with a progress arc, required pace breakdown, and glance view.

<p align="center">
  <img src="screenshots/overview.png" alt="Overview page" width="220" />
  &nbsp;&nbsp;&nbsp;
  <img src="screenshots/pace.png" alt="Pace page" width="220" />
</p>

## Features

- **Progress arc** — visual ring showing how far you've come
- **3 swipeable pages** — Overview, Required Pace, and Settings
- **Daily / Monthly / Yearly goals** — pick the tracking period that suits you
- **Glance view** — percentage and progress visible in the widget carousel without opening the app
- **Customizable colors** — choose accent, ahead-of-pace, and behind-pace colors
- **Starting Steps** — account for steps taken before installing the app

## Supported Devices

Fenix 8 (43 mm, 47 mm, Pro 47 mm, Solar 47 mm, Solar 51 mm) · Fenix 7 / 7S / 7X · Fenix 6 / 6S / 6X Pro · Forerunner 245M · Forerunner 255S / 255M · Forerunner 265 / 265S · Forerunner 945 / 955 / 965 · Venu 2 / 2S · Venu 3 / 3S

## Getting Started

### Prerequisites

- [Garmin Connect IQ SDK](https://developer.garmin.com/connect-iq/sdk/) (8.4.1 or later)
- Java Runtime (required by SDK tools)
- A developer key (`.der` file) for signing — see [Generating a Key](#generating-a-developer-key)

### Generating a Developer Key

```bash
openssl genrsa -out developer_key.pem 4096
openssl req -new -x509 -key developer_key.pem -out developer_key.der -days 3650 -outform DER
```

Store the key somewhere safe. It is **unrecoverable** if lost and required for all future app updates.

### Build for Simulator

```bash
monkeyc -w -d fenix847mm -o bin/StepGoalTracker.prg -f monkey.jungle -y /path/to/developer_key.der
```

### Run in Simulator

```bash
simulator.exe                           # launch the simulator
monkeydo bin/StepGoalTracker.prg fenix847mm   # deploy
```

### Build Store Package (.iq)

```bash
monkeyc -e -w -o bin/StepGoalTracker.iq -f monkey.jungle -y /path/to/developer_key.der
```

This compiles for all 23 supported device variants and produces a single `.iq` file for store upload.

## Project Structure

```
├── manifest.xml              App identity, devices, permissions
├── monkey.jungle             Build configuration
├── resources/
│   ├── drawables.xml         Launcher icon reference
│   ├── launcher_icon.png     App icon (40x40)
│   ├── properties.xml        Default setting values
│   ├── settings.xml          Settings UI (Garmin Connect app)
│   └── strings.xml           Localized strings
└── source/
    ├── StepGoalApp.mc        App entry point
    ├── StepGoalView.mc       Main widget view (3 pages, all drawing)
    ├── StepGoalGlanceView.mc Glance view for widget carousel
    └── StepGoalDelegate.mc   Input handler (swipe/tap navigation)
```

## How It Works

- **Today's steps** are read from `ActivityMonitor.getInfo().steps` (no permissions required).
- **Yearly/monthly accumulation** — the watch API only provides 7–30 days of history, so the app stores daily totals in `Application.Storage` and sums them for the current period.
- **Period rollover** — when the year or month changes, the accumulated count resets automatically.
- **Starting Steps** — a user setting that lets people enter steps already completed before installing the app, so mid-period installs still track correctly.

## Configuration

Settings are configured through the Garmin Connect mobile app:

| Setting | Description | Default |
|---------|-------------|---------|
| Goal Type | Yearly, Monthly, or Daily | Yearly |
| Step Goal | Target step count for the period | 3,650,000 |
| Starting Steps | Steps already completed this period | 0 |
| Accent Color | Progress arc and highlight color | Blue |
| Behind Color | Color when behind pace | Red |
| Ahead Color | Color when ahead of pace | Green |

> **Note:** Sideloaded apps cannot access Garmin Connect settings. They use the defaults from `properties.xml`. Only store-installed apps get the full settings UI.

## Device Compatibility Notes

- **FR 245M** — enforces a hard limit of 9 function arguments per call. All draw functions in this project stay within that limit.
- **No `Fit` permission** — `ActivityMonitor.getInfo()` works without any declared permissions. Including `Fit` would break widgets on FR 245M.
- **`has` checks** — all API access uses compile-time `has` checks for cross-device safety.

## License

[MIT](LICENSE)
