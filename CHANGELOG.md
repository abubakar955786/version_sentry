## 2.0.3

Rolls up the 2.0.3 betas below.

- **Android:** builds with AGP 9 / Gradle 9.5 / Flutter 3.50: compiles against API 36 (fixes the
  `checkDebugAarMetadata` failure with `package_info_plus` 10), uses built-in Kotlin instead of
  applying the Kotlin Gradle Plugin, targets Java 17 and always sets the `namespace`. `minSdk`
  stays 21.
- **Dependencies:** `material_ui` is loosened to `^1.13.0`.
- **Logging:** a failed store lookup logs one line instead of a stack trace.
- **README:** shorter prompt table, and the Android background update screenshot is shown smaller on
  pub.dev too.

## 2.0.3-beta.3

- README: the "When each prompt shows" table is shorter and easier to read, and the Android
  background update screenshot is smaller.

## 2.0.3-beta.2

- A failed store lookup (for example with no network) now logs a single line instead of a full
  stack trace.
- README: the Android background update screenshot is smaller, without the empty space above it.

## 2.0.3-beta.1

### Android
- Fixes the `:version_sentry:checkDebugAarMetadata` build failure with `package_info_plus` 10:
  the plugin now compiles against Android API 36 (`compileSdk 36`). `minSdk` stays 21.
- Migrates to built-in Kotlin. The plugin no longer applies the Kotlin Gradle Plugin, so Flutter no
  longer warns that `version_sentry` applies KGP. Works with `android.builtInKotlin` on or off.
- Targets Java 17 instead of Java 8, removing the "source/target value 8 is obsolete" warnings.
- Sets the `namespace` unconditionally, as AGP 9 requires.
- The example app now builds with AGP 9.3 and Gradle 9.5.

### Dependencies
- Loosens `material_ui` to `^1.13.0`, so apps whose other dependencies clash with 1.14 no longer
  need a `dependency_overrides`. The minimum SDK is unchanged: Dart 3.13 / Flutter 3.47.

## 2.0.2

- Declared iOS as a supported platform, so pub.dev lists both Android and iOS. iOS stays Dart-only
  (no native code): the store check and prompts work, and Update opens the App Store.
- Screenshots in the README now render at the same height.

## 2.0.1

### Docs
- Shorter README: features, usage, when each prompt shows, custom UI and programmatic checks, with
  the Android background update section last.
- Updated the Android background update screenshot.

## 2.0.0

First stable 2.x release. It rolls up every 2.0.0 beta below. Coming from 1.x, this is what changed.

### Breaking (from 1.4.0)
- **Version Sentry is now a Flutter plugin with Android platform code.** It requires Dart `3.13`,
  Flutter `3.47` and Android `minSdk 21`.
- **`VersionSentryWidget` takes only these parameters:** `child`, `androidBackgroundUpdate`,
  `showMajorUpdate`, `showMinorUpdate`, `showPatchUpdate`, `minorUpdateReminder`,
  `patchUpdateReminder`, `androidBackgroundUpdateReminder`, `majorReleaseNote`, `minorReleaseNote`,
  `patchReleaseNote`, `onMajorUpdate`, `onMinorUpdate` and `onPatchUpdate`.
- `showPatchAndMinorUpdate` is replaced by `showMinorUpdate` and `showPatchUpdate`. **Patch updates
  no longer prompt by default.** Set `showPatchUpdate: true` to turn them back on.
- `reminderEvery` is replaced by one reminder per prompt: `minorUpdateReminder`,
  `patchUpdateReminder` and `androidBackgroundUpdateReminder`, each 12 hours by default. Major
  updates are never throttled.
- All styling parameters were removed (`titleStyle`, `releaseNotesTextStyle`, `backgroundColor`,
  `appBarColor`, `primacyColor`, `iconWidget`, `updateButtonStyle`, `cancelButtonStyle`,
  `updateButtonText`, `cancelButtonText`). The built-in screens follow your app's `Theme`; for custom
  UI, use the `on*Update` handlers.
- The `releaseNotes` parameter, `sowStaticReleaseNotes` and `showStaticReleaseNotes` were removed in
  favour of `majorReleaseNote`, `minorReleaseNote` and `patchReleaseNote`. The store's own notes are
  still on `VersionSentryInfo.releaseNotes`.
- `packageName`, `bundleId` and `androidHtmlReleaseNotes` were removed from the widget. They remain on
  `VersionSentry.versionSentryInfo()`.
- `iOSAppStoreCountry` and `androidPlayStoreCountry` were removed. The storefront and page language
  now come from the device's locale.
- `VersionSentryWidget` no longer wraps `child` in its own `Scaffold`.

### Added
- **Android background update** (`androidBackgroundUpdate`, default `true`). Play's own **Update
  available** dialog, then a background download and install via Google Play's in-app update API.
  Ignored on iOS.
- **`VersionSentryAutoUpdate`**, a standalone API for Play's in-app update: status, download
  percentage, `start()`, `startImmediate()` and `completeInstall()`.
- **`onMajorUpdate`, `onMinorUpdate` and `onPatchUpdate`** to show your own UI instead of a built-in
  screen. Each is handed the `VersionSentryInfo`.
- **One popup per launch**, chosen in this order: a major update (when shown), then Play's
  background update, then the minor or patch prompt. See **When each prompt shows** in the README.

### Fixed
- `showMajorUpdate` and `showPatchAndMinorUpdate` were accepted but never read.
- A bump moving several numbers at once (1.0.0 -> 2.1.1) stacked the bottom sheet on the major
  screen. The largest moved number now wins.
- Prompts could be shown after the host widget was disposed, crashing the app.
- `releaseNotes` fell back to `'0.0.0'` when a store lookup failed.
- Failing to open a store URL threw a raw `String`; it now logs and returns.
- The major-update screen no longer replaces the host route, and blocks the back button instead.

## 2.0.0-beta.7

### Breaking
- **`autoUpdate` is renamed `androidBackgroundUpdate`** on `VersionSentryWidget`, so it's clear the
  option is Android-only and runs in the background. Same default (`true`).
- **`updateReminder` is split into three reminders**, each with its own stored timestamp and a
  12-hour default: `minorUpdateReminder`, `patchUpdateReminder` and
  `androidBackgroundUpdateReminder` (how long before Play's update dialog shows again).

### Changed
- **Only one popup per launch.** The widget now checks the store and Play together and picks in this
  order: a major update when it is shown (`onMajorUpdate` set or `showMajorUpdate` on), even with
  `androidBackgroundUpdate` on, since a major update can't be skipped; then Play's background update;
  then the minor / patch prompt.
- While Play offers an update, minor and patch prompts no longer show after the user declines Play's
  dialog, or while `androidBackgroundUpdateReminder` holds it back. They still show when Play has no
  update for the build (for example, builds not installed from Play).
- A major update that isn't shown (`showMajorUpdate: false`, no `onMajorUpdate`) now falls back to
  Play's background update when one is available.

### Docs
- Added an Android background update screenshot to the README.
- New README section, **When each prompt shows**, covering every case: the order of checks,
  a combined case table, reminders, and what each button does.
- The minor-update screenshot is now `minor_update.png`, labelled "Minor Update".

## 2.0.0-beta.6

### Added / Changed
- **`autoUpdate` is back on `VersionSentryWidget` (default `true`), updating in the background
  with no UI.** On Android, when Play has an update the widget downloads it and installs it as soon
  as the download finishes, showing none of its prompts. If Play has no update or the user declines
  Play's dialog, the prompts show as before. Listen to `VersionSentryAutoUpdate.progress` if you
  want to show progress yourself.

## 2.0.0-beta.5

### Breaking
- **`onMajorUpdate`, `onMinorUpdate` and `onPatchUpdate` now receive `VersionSentryInfo`** instead
  of `VersionSentryUpdateRequest`: `(context, info)`. Open `info.storeUrl` to send the user to the
  store. `VersionSentryUpdateHandler` moved to `version_sentry_widget.dart`.
- `VersionSentryUpdateRequest` is now internal to the built-in screens.

## 2.0.0-beta.4

### Changed
- **Major-update header background** now blends `primaryColor` over `scaffoldBackgroundColor`
  instead of using a semi-transparent `Scaffold` background, fixing appearance in light themes.
- Hid the `currentVersion → storeVersion` subtitle on the built-in major-update screen and bottom
  sheet, tightened spacing, and reduced the release-note font size by 1.

## 2.0.0-beta.3

### Breaking
- **The built-in screens no longer download in-app.** Tapping **Update** on the major-update screen or
  the update sheet now always opens the Play Store or App Store page, and neither screen shows a
  progress bar or an Install button any more.
- **`autoUpdate` is removed from `VersionSentryWidget`.** For an in-app download on Android, use
  `VersionSentryAutoUpdate` directly: listen to `VersionSentryAutoUpdate.progress` (e.g. in
  `initState`), call `start()`, and `completeInstall()` once the status is `downloaded`.
- `VersionSentryUpdateProgressView` and `VersionSentryProgressBuilder` are removed, along with
  `update_progress_view.dart` and `version_sentry_progress_builder.dart`.
- `VersionSentryUpdateRequest` loses `progress`, `progressStream`, `onInstall`, `isBusy`,
  `isReadyToInstall`, `percent` and `copyWith`; `onUpdate` now opens the store page.

## 2.0.0-beta.2

### Breaking
- **`minorUpdateReminder` is renamed `updateReminder`.** It throttles minor and patch prompts alike
  (major updates still prompt on every launch), so the old name undersold it. Same default, 12 hours.
- **`VersionSentryPatchUpdateSheet` is removed**, along with
  `package:version_sentry/version_sentry_widget/patch_bottom_sheet.dart`. Patch updates now use the
  same `VersionSentryUpdateSheet` as minor updates when `showPatchUpdate` is `true`; only the message
  differs — `patchReleaseNote` instead of `minorReleaseNote`.

## 2.0.0-beta.1

### Added
- **Auto update on Android.** `autoUpdate` on `VersionSentryWidget` (default `true`) downloads the
  update inside the app via Google Play's in-app update API instead of opening the store page.
- **`VersionSentryAutoUpdate`**, a standalone API reporting the install status
  (`pending` / `downloading` / `downloaded` / `installing` / `installed` / `failed` / `canceled`) and
  the download percentage, plus `completeInstall()` to apply a finished download.
- `showMinorUpdate` and `showPatchUpdate`, replacing the combined flag. Patch updates are now silent
  by default; minor updates still show the bottom sheet.
- `majorReleaseNote`, `minorReleaseNote` and `patchReleaseNote`, one per update type, each with a
  built-in default message.
- **A dedicated patch sheet**, `VersionSentryPatchUpdateSheet`. Patch releases no longer reuse the
  minor sheet: the new one is compact — title and version pair on one row, a plain `Later` button —
  since a bug-fix release rarely earns a full-width interruption. Still off by default
  (`showPatchUpdate: false`), and it drives the same update flow.
- The built-in screens now show a download progress bar and the current version pair.
- **`onMajorUpdate`, `onMinorUpdate` and `onPatchUpdate`** on `VersionSentryWidget`, for showing your
  own prompt instead of a built-in screen. Each is handed a `BuildContext` and the same
  `VersionSentryUpdateRequest` the built-in screens use, so a custom screen drives the same flow.
  A handler replaces the built-in screen outright and the matching `show*` flag no longer applies —
  the flags only gate the built-in screens. `minorUpdateReminder` still throttles minor and patch
  handlers; major handlers fire on every launch.

### Fixed
- `showMajorUpdate` and `showPatchAndMinorUpdate` were accepted but never read, so both prompts
  always showed.
- A bump moving several version numbers at once (1.0.0 -> 2.1.1) pushed the blocking major screen and
  then stacked the bottom sheet on top of it. The largest moved number now wins outright.
- The update prompts could be shown after the host widget was disposed, crashing the app.
- `showStaticReleaseNotes: false` left the release notes empty instead of showing the store's notes.
- `releaseNotes` fell back to the string `'0.0.0'` when a store lookup failed.
- Failing to open a store URL threw a raw `String`; it now logs and returns.
- The major-update screen no longer replaces the host route, and blocks the back button instead.

### Breaking
- **This package is now a Flutter plugin with Android platform code.** It requires
  Android `minSdk 21`, Dart `3.6.0` and Flutter `3.27.0`.
- `autoUpdate` defaults to `true`, so on Android the Update button now downloads in-app rather than
  opening the store page. Pass `autoUpdate: false` for the 1.x behaviour.
- **`VersionSentryWidget` was cut back to twelve parameters.** It now takes `child`, `autoUpdate`,
  `showMajorUpdate`, `showMinorUpdate`, `showPatchUpdate`, `minorUpdateReminder`, `majorReleaseNote`,
  `minorReleaseNote`, `patchReleaseNote`, `onMajorUpdate`, `onMinorUpdate` and `onPatchUpdate` —
  nothing else. All the styling parameters are gone; custom UI goes through the three handlers.
- **`reminderEvery` is renamed `minorUpdateReminder`**, and is no longer nullable — it defaults to
  12 hours. The name now says which prompts it throttles: minor and patch, never major.
- `showPatchAndMinorUpdate` is replaced by `showMinorUpdate` / `showPatchUpdate`. **Patch updates no
  longer prompt by default** — set `showPatchUpdate: true` to restore that.
- All styling parameters were removed: `titleStyle`, `releaseNotesTextStyle`, `backgroundColor`,
  `appBarColor`, `primacyColor`, `iconWidget`, `updateButtonStyle`, `cancelButtonStyle`,
  `updateButtonText`, `cancelButtonText`. The built-in screens follow the app's `Theme` instead.
- The `releaseNotes` widget parameter, `sowStaticReleaseNotes` and `showStaticReleaseNotes` were
  removed in favour of the `majorReleaseNote` / `minorReleaseNote` strings.
- `packageName`, `bundleId` and `androidHtmlReleaseNotes` were removed from the widget. They remain
  on `VersionSentry.versionSentryInfo()`.
- **`iOSAppStoreCountry` and `androidPlayStoreCountry` were removed**, from both the widget and
  `VersionSentry.versionSentryInfo()`. The storefront and page language now come from the device's
  own locale (`Platform.localeName`): the region subtag becomes the App Store `country`, and the full
  locale becomes the Play Store `hl`. A device reporting no region keeps Apple's default storefront,
  and an unreadable locale falls back to `en_US` on Play.
- `VersionSentryWidget` no longer wraps `child` in its own `Scaffold`, which previously nested a
  second one inside your app.
- `VersionSentryMajorUpdateScreen` and the bottom sheet now take a single
  `VersionSentryUpdateRequest` instead of a long parameter list.

## 1.4.0
- Fix Apple Store or Play Store Url

## 1.3.0
- Improved Play Store scraping
- Fixed update check issues

## 0.0.1

* TODO: Describe initial release.
