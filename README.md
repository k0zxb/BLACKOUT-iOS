<p align="center">
  <img src="Blackout/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png" width="120" alt="BLACKOUT app icon">
</p>

<h1 align="center">BLACKOUT</h1>

<p align="center">Wallpapers, icons, widgets and themes for a darker, calmer iPhone.</p>

BLACKOUT is a native SwiftUI customization app built around true OLED black. Everything runs on the device: no account, no analytics, no network requests, no third-party dependencies.

## Features

- **Home**: active theme, current wallpaper, live battery and storage, shortcuts, recent themes, featured wallpapers.
- **Wallpaper studio**: 20 original wallpapers, categories, search, favorites, collections, import from Photos, full-screen preview with Lock Screen and Home Screen mock-ups, save to Photos.
- **Icon studio**: 6 packs covering 24 apps, editable collections, per-icon symbol, color, weight and size, 1024 px export, and a guide to installing icons with Shortcuts.
- **Widget studio**: clock, date, battery and text widgets in small and medium sizes, with live previews. Date and battery also work on the Lock Screen.
- **Themes**: 6 built in, plus your own. A theme sets the accent, wallpaper, icon set and widget typeface together.
- **Device**: battery level and state, storage, model, iOS version, Low Power Mode and screen. A value iOS doesn't report is shown as unavailable, never estimated.
- **Settings**: accent, card surface, grid columns, launch tab, haptics, animations, privacy details, reset and erase.

## Screenshots

| Home | Wallpaper preview | Icon pack |
| --- | --- | --- |
| ![Home screen](docs/screenshots/home.png) | ![Wallpaper preview screen](docs/screenshots/wallpaper-detail.png) | ![Icon pack screen](docs/screenshots/icon-pack.png) |

| Widget studio | Theme | Device |
| --- | --- | --- |
| ![Widget studio screen](docs/screenshots/widgets.png) | ![Theme screen](docs/screenshots/theme-detail.png) | ![Device screen](docs/screenshots/device.png) |

## Technology

Swift, SwiftUI, WidgetKit, PhotosUI, Photos and ImageIO. Choices are stored as JSON in `UserDefaults`; imported images are stored in Application Support. The app and the widget extension share widget designs through an App Group.

Requires iOS 17 or later, iPhone, portrait.

## Build

You need a Mac with Xcode 16 or later.

1. Clone the repository and open `Blackout.xcodeproj`.
2. Select the `Blackout` scheme and an iPhone simulator, then press Run.

To run on your own iPhone:

1. In the project's build settings, change `BLACKOUT_BUNDLE_ID` to an identifier of your own. The widget identifier and App Group follow from it.
2. Under Signing & Capabilities, choose your team for both `Blackout` and `BlackoutWidget`.

From the command line:

```sh
xcodebuild -project Blackout.xcodeproj -scheme Blackout \
  -destination 'platform=iOS Simulator,name=<your simulator>' build
```

GitHub Actions builds the app for the simulator and for devices, then runs the unit tests, the UI tests and a screenshot tour on every push to `main`.

## Project layout

| Path | Contents |
|---|---|
| `Blackout/App` | Entry point, tab bar, `Store` (app state and persistence) |
| `Blackout/Models` | Wallpapers, icons, themes, image files |
| `Blackout/DesignSystem` | Colors, type, components, motion, wordmark |
| `Blackout/Features` | One folder per screen area |
| `Shared` | Code used by both the app and the widgets |
| `BlackoutWidget` | Widget extension |
| `BlackoutTests`, `BlackoutUITests` | Tests |
| `tools/make_wallpapers.py` | Generates the bundled wallpapers |

## Status

Beta. The app builds with Xcode, and the unit tests, the main user journey and a tour of every main screen pass on iPhone 16 and iPhone SE simulators running iOS 18.

Not yet checked on a physical iPhone: haptics, saving to Photos, battery readings, widgets on the Home Screen and Lock Screen, and installing icons through Shortcuts.

Test builds are on the [Releases](../../releases) page as an IPA for sideloading. After a sideloading tool re-signs the app, widgets may show their default design instead of your custom one, depending on the tool.

## What iOS doesn't allow

- An app can't set your wallpaper. BLACKOUT saves it to Photos, and you set it from there.
- An app can't replace other apps' icons. Custom icons are Home Screen shortcuts that open the app, so they don't show notification badges.
- An app can't place widgets for you, and iOS decides when widgets refresh, so a battery widget can lag behind.
- Apps can't read battery health or cycle count.

## License

No license has been chosen yet, so all rights are reserved.
