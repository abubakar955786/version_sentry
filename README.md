Version Sentry
================

Checks the Play Store (Android) or App Store (iOS) for a newer version of your app and prompts the
user to update. On Android it can also update in the background through Google Play.

## 📱 Screenshots

| Minor Update | Major Update | Android Background Update |
|----------------------|--------------|---------------------------|
| <img src="https://raw.githubusercontent.com/abubakar955786/version_sentry/main/screenshots/minor_update.png" alt="minor_update" height="500"> | <img src="https://raw.githubusercontent.com/abubakar955786/version_sentry/main/screenshots/major_update.png" alt="major_update" height="500"> | <img src="https://raw.githubusercontent.com/abubakar955786/version_sentry/main/screenshots/background_update.png" alt="android_background_update" height="500"> |

## Features

1. Fetches the latest version from the Play Store (Android) or App Store (iOS)
2. Provides information about the current version, store version, and update requirements
3. Looks the app up in the device's own storefront and language, taken from the OS locale
4. Separate prompts for major, minor and patch updates, each individually switchable
5. Background download and install on Android (`androidBackgroundUpdate`), with only Play's own dialog
6. Update button opens the Play Store or App Store; `VersionSentryAutoUpdate` exposes live status and
   download percentage
7. Built-in screens that follow your app's `Theme`, with overridable release notes
8. Only one popup per launch, with a separate reminder interval for each prompt
9. Your own UI per update type through `onMajorUpdate` / `onMinorUpdate` / `onPatchUpdate`

## Usage

```dart
import 'package:version_sentry/version_sentry_widget/version_sentry_widget.dart';

VersionSentryWidget(
  androidBackgroundUpdate: true, // Android only
  showMajorUpdate: true,
  showMinorUpdate: true,
  showPatchUpdate: false,
  child: const MyHomePage(),
)
```

| Parameter                         | Default    | Purpose                                              |
|-----------------------------------|------------|------------------------------------------------------|
| `child`                           | required   | Your app                                             |
| `androidBackgroundUpdate`         | `true`     | **Android only.** Update in the background via Play  |
| `showMajorUpdate`                 | `true`     | Blocking full-screen prompt                          |
| `showMinorUpdate`                 | `true`     | Bottom sheet                                         |
| `showPatchUpdate`                 | `false`    | Bottom sheet for patch releases                      |
| `minorUpdateReminder`             | `12 hours` | Wait before showing the minor prompt again           |
| `patchUpdateReminder`             | `12 hours` | Wait before showing the patch prompt again           |
| `androidBackgroundUpdateReminder` | `12 hours` | Wait before showing Play's update dialog again       |
| `majorReleaseNote`                | built-in   | Message on the major screen                          |
| `minorReleaseNote`                | built-in   | Message on the minor sheet                           |
| `patchReleaseNote`                | built-in   | Message on the patch sheet                           |
| `onMajorUpdate`                   | `null`     | Your own major UI                                    |
| `onMinorUpdate`                   | `null`     | Your own minor UI                                    |
| `onPatchUpdate`                   | `null`     | Your own patch UI                                    |

## When each prompt shows

Versions are `major.minor.patch`. One prompt shows per launch, the first match in this order:

1. **Major** — if `showMajorUpdate` is `true` or `onMajorUpdate` is set. Shows on every launch.
2. **Android background update** — if `androidBackgroundUpdate` is `true` and Play has an update.
   Minor and patch prompts are then skipped.
3. **Minor** — if `showMinorUpdate` is `true` or `onMinorUpdate` is set.
4. **Patch** — if `showPatchUpdate` is `true` or `onPatchUpdate` is set.

| Store says | Play has an update?¹ | Shows                                       |
|------------|----------------------|---------------------------------------------|
| major      | any                  | Major screen / `onMajorUpdate`              |
| major (off)² | yes                | Play's dialog                               |
| minor      | yes                  | Play's dialog                               |
| minor      | no                   | Minor sheet / `onMinorUpdate`               |
| patch      | yes                  | Play's dialog                               |
| patch      | no                   | Patch sheet / `onPatchUpdate` (off by default) |
| no update  | yes                  | Play's dialog                               |

¹ Always "no" on iOS, with `androidBackgroundUpdate: false`, or for builds not installed from Play.
² `showMajorUpdate: false` and no `onMajorUpdate`.

The largest number wins (1.0.0 → 2.1.1 is a major update), and a prompt that is turned off never falls
back to a smaller one. If a prompt's reminder hasn't passed, nothing shows that launch.

## Your own UI

A handler replaces the built-in screen for its type, whatever the `show*` flag says:

```dart
VersionSentryWidget(
  onMajorUpdate: (context, info) => Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => MyForcedUpdateScreen(info: info)),
  ),
  onMinorUpdate: (context, info) => showModalBottomSheet(
    context: context,
    builder: (_) => MyUpdateSheet(info: info),
  ),
  child: const MyApp(),
)
```

Open `info.storeUrl` (for example with `url_launcher`) to send the user to the store.

## Check for updates yourself

```dart
import 'package:version_sentry/version_sentry.dart';

final info = await VersionSentry.versionSentryInfo();

info?.currentVersion; // 1.0.0
info?.storeVersion;   // 1.4.0
info?.needsUpdate;    // true
info?.isMajorUpdate;  // false
info?.isMinorUpdate;  // true
info?.isPatchUpdate;  // false
info?.releaseNotes;   // store release notes
info?.storeUrl;       // store page
```

It never throws on a network failure: you get `storeVersion: '0.0.0'` and every flag `false`.

## Android background update

> **Android only.** Ignored on iOS, where Apple provides no API for an app to install its own update.

With `androidBackgroundUpdate: true`, Play shows its own **Update available** dialog. Once the user
accepts, the update downloads in the background and installs when it finishes (the app restarts).

- The app must be **installed from Google Play**. `flutter run` builds never get an update; test with
  [internal app sharing](https://play.google.com/console/internal-app-sharing/) or an internal
  testing track.
- Android 5.0 (API 21) or higher.

To run the flow yourself, set `androidBackgroundUpdate: false` and use `VersionSentryAutoUpdate`:

```dart
import 'package:version_sentry/auto_update/version_sentry_auto_update.dart';

VersionSentryAutoUpdate.progress.listen((progress) {
  print('${progress.status.name} ${progress.percent ?? '-'}%');
  if (progress.status.isReadyToInstall) VersionSentryAutoUpdate.completeInstall();
});

if (await VersionSentryAutoUpdate.isUpdateAvailable()) {
  await VersionSentryAutoUpdate.start();
}
```

| Member                | Purpose                                         |
|-----------------------|-------------------------------------------------|
| `isUpdateAvailable()` | Whether Play has an update                      |
| `start()`             | Background download, app stays usable           |
| `startImmediate()`    | Play's blocking full-screen update              |
| `progress`            | Status and download percentage                  |
| `completeInstall()`   | Install a finished download and restart         |
