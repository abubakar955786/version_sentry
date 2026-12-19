Version Sentry
================

A Flutter package to help apps stay up-to-date by fetching the latest version from the Play Store
(Android) or App Store (iOS) and prompting the user to update. On Android it can download and install
the update in the background instead (`androidBackgroundUpdate`, on by default); otherwise tapping
**Update** opens the store page.

## 📱 Screenshots

| Minor Update | Major Update | Android Background Update |
|----------------------|--------------|---------------------------|
| ![minor_update](https://raw.githubusercontent.com/abubakar955786/version_sentry/main/screenshots/minor_update.png) | ![major_update](https://raw.githubusercontent.com/abubakar955786/version_sentry/main/screenshots/major_update.png) | ![android_background_update](https://raw.githubusercontent.com/abubakar955786/version_sentry/main/screenshots/android_background_update.png) |

-----

## Understanding the version numbers

Version Sentry reads your version as **semantic versioning**, the `major.minor.patch` scheme Flutter
uses in `pubspec.yaml`. Take version **`1.2.3`**:

```
    1   .   2   .   3
    │       │       │
    │       │       └── patch  → bug fixes only, nothing new to learn
    │       └────────── minor  → new features, still backwards compatible
    └────────────────── major  → breaking or mandatory changes
```

Version Sentry compares your installed version against the store version and tells you **which of the
three numbers moved**:

| Installed | Store   | Moved | Flag             | Meaning                                       |
|-----------|---------|-------|------------------|-----------------------------------------------|
| `1.2.3`   | `2.0.0` | major | `isMajorUpdate`  | Breaking change — the user must update        |
| `1.2.3`   | `1.3.0` | minor | `isMinorUpdate`  | New features — worth telling the user         |
| `1.2.3`   | `1.2.4` | patch | `isPatchUpdate`  | Bug fixes — usually not worth interrupting    |

### One release can move more than one number

This catches people out. The three flags are **independent comparisons**, not a single category.
Going from `1.0.0` to `2.1.1` moves *all three* numbers, so all three flags are `true`:

```dart
info.isMajorUpdate; // true  (1 → 2)
info.isMinorUpdate; // true  (0 → 1)
info.isPatchUpdate; // true  (0 → 1)
```

So **always check `isMajorUpdate` first**. `VersionSentryWidget` already does: the largest moved
number wins, and you get one prompt, never three.

-----

## What each update type shows

`VersionSentryWidget` picks the prompt from the update type:

| Update type | Default prompt                            | Flag              | Default |
|-------------|-------------------------------------------|-------------------|---------|
| **major**   | Blocking full-screen, cannot be dismissed | `showMajorUpdate` | `true`  |
| **minor**   | Dismissible bottom sheet                  | `showMinorUpdate` | `true`  |
| **patch**   | Same bottom sheet, off by default         | `showPatchUpdate` | `false` |

Patch updates are silent by default — a bug-fix release rarely justifies interrupting someone. Turn
`showPatchUpdate: true` on to get the same bottom sheet minor updates use, carrying
`patchReleaseNote` instead of `minorReleaseNote`. Each has its own reminder: `minorUpdateReminder` and
`patchUpdateReminder`.

Setting a flag to `false` means **no prompt for that update type**, not "fall back to a smaller one".
A major update with `showMajorUpdate: false` shows nothing.

### When each prompt shows

Every launch shows **at most one** prompt. `VersionSentryWidget` checks the store version and, on
Android with `androidBackgroundUpdate` on, asks Play whether it has an update. It then goes through
these steps in order and stops at the first one that applies:

| Step | Condition                                                                                   | What shows                                              |
|------|---------------------------------------------------------------------------------------------|---------------------------------------------------------|
| 0    | Not Android or iOS (web, desktop)                                                           | Nothing. The widget does no check at all                |
| 1    | **Major** update, and `onMajorUpdate` is set or `showMajorUpdate` is `true`                 | `onMajorUpdate`, or the built-in major screen. Every launch, no reminder |
| 2    | Android, `androidBackgroundUpdate` is `true` and **Play has an update**                     | Play's **Update available** dialog, if `androidBackgroundUpdateReminder` has passed; otherwise nothing |
| 3    | **Minor** update, and `onMinorUpdate` is set or `showMinorUpdate` is `true`                 | `onMinorUpdate`, or the update sheet, if `minorUpdateReminder` has passed; otherwise nothing |
| 4    | **Patch** update, and `onPatchUpdate` is set or `showPatchUpdate` is `true`                 | `onPatchUpdate`, or the update sheet, if `patchUpdateReminder` has passed; otherwise nothing |
| —    | None of the above                                                                           | Nothing                                                 |

Three rules decide the rest:

- **The largest moved number wins.** 1.0.0 → 2.1.1 is a major update only. If its prompt is off, it
  never falls back to the minor or patch prompt (only to step 2).
- **Major beats Play.** A major update can't be skipped, so when it is shown, Play's dialog is not.
- **Play beats minor and patch.** Once Play reports an update, steps 3 and 4 are skipped, even if
  Play's dialog is held back by its reminder or the user declines it. Two update popups never stack.

#### Every case

> **`androidBackgroundUpdate` is Android only.** On iOS it is ignored and Play is never asked, so
> read the **Play has an update?** column as "no". The same applies on Android with
> `androidBackgroundUpdate: false`, and for any build not installed from Google Play (`flutter run`,
> an APK, another store): Play only offers updates to builds it installed.

| Store says                | Play has an update? | Your settings                                   | What shows                           |
|---------------------------|---------------------|-------------------------------------------------|--------------------------------------|
| major                     | yes or no           | `showMajorUpdate: true` or `onMajorUpdate` set  | Major screen / `onMajorUpdate`       |
| major                     | yes                 | `showMajorUpdate: false`, no `onMajorUpdate`    | Play's dialog                        |
| major                     | no                  | `showMajorUpdate: false`, no `onMajorUpdate`    | Nothing                              |
| minor                     | yes                 | any                                             | Play's dialog (minor prompt skipped) |
| minor                     | no                  | `showMinorUpdate: true` or `onMinorUpdate` set  | Update sheet / `onMinorUpdate`       |
| minor                     | no                  | `showMinorUpdate: false`, no `onMinorUpdate`    | Nothing                              |
| patch                     | yes                 | any                                             | Play's dialog (patch prompt skipped) |
| patch                     | no                  | `showPatchUpdate: true` or `onPatchUpdate` set  | Update sheet / `onPatchUpdate`       |
| patch                     | no                  | defaults (`showPatchUpdate: false`, no handler) | Nothing                              |
| no update / lookup failed | yes                 | any                                             | Play's dialog                        |
| no update / lookup failed | no                  | any                                             | Nothing                              |

The store and Play can disagree for a while during a staged rollout, which is why both columns
exist.

#### Reminders

The tables above assume the reminder for that prompt has passed. If it hasn't, **nothing** shows on
that launch. No other prompt shows in its place.

| Prompt                     | Reminder                          | Default    |
|----------------------------|-----------------------------------|------------|
| Major screen / handler     | none: shows on every launch       | —          |
| Play's dialog (Android)    | `androidBackgroundUpdateReminder` | `12 hours` |
| Minor sheet / handler      | `minorUpdateReminder`             | `12 hours` |
| Patch sheet / handler      | `patchUpdateReminder`             | `12 hours` |

The reminder starts when the prompt is shown, whatever the user then taps.

#### What the buttons do

| Prompt        | Update button                                                     | Dismiss                                  |
|---------------|-------------------------------------------------------------------|------------------------------------------|
| Major screen  | Opens the Play Store / App Store page                             | Not possible. Back is blocked            |
| Update sheet  | Opens the Play Store / App Store page                             | Cancel or swipe down; returns after its reminder |
| Play's dialog | Downloads in the background, then installs and restarts the app   | Close (✕); returns after `androidBackgroundUpdateReminder` |

These flags gate the built-in prompts. To show your own UI instead, pass `onMajorUpdate`,
`onMinorUpdate` or `onPatchUpdate` — see [Your own UI](#your-own-ui).

> **Upgrading from 1.x:** `showPatchAndMinorUpdate` controlled minor and patch together. It is
> replaced by `showMinorUpdate` and `showPatchUpdate`; the old flag was removed in 2.0.0.

-----

## Usage

```dart
import 'package:flutter/material.dart';
import 'package:version_sentry/version_sentry_widget/version_sentry_widget.dart';

class MyHomePage extends StatelessWidget {
  const MyHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return VersionSentryWidget(
      androidBackgroundUpdate: true, // Android only: Play's dialog + background download. Ignored on iOS

      showMajorUpdate: true,
      showMinorUpdate: true,
      showPatchUpdate: false,

      minorUpdateReminder: const Duration(hours: 12),
      patchUpdateReminder: const Duration(hours: 12),
      androidBackgroundUpdateReminder: const Duration(hours: 12),

      child: Scaffold(
        appBar: AppBar(title: const Text('Version Sentry')),
        body: const Text('Your Widget'),
      ),
    );
  }
}
```

That's the whole widget API. Every parameter is optional except `child`:

| Parameter                 | Default    | Purpose                                                  |
|---------------------------|------------|----------------------------------------------------------|
| `child`                   | required   | Your app. Rendered unchanged, with prompts over it       |
| `androidBackgroundUpdate` | `true`     | **Android only.** Play's dialog + background download and install. Ignored on iOS |
| `showMajorUpdate`         | `true`     | Blocking full-screen prompt                              |
| `showMinorUpdate`         | `true`     | Dismissible bottom sheet                                 |
| `showPatchUpdate`         | `false`    | Same sheet, for patch releases                           |
| `minorUpdateReminder`     | `12 hours` | Wait before showing the minor prompt again               |
| `patchUpdateReminder`     | `12 hours` | Wait before showing the patch prompt again               |
| `androidBackgroundUpdateReminder` | `12 hours` | Wait before showing Play's update dialog again   |
| `majorReleaseNote`        | built-in   | Message on the major-update screen                       |
| `minorReleaseNote`        | built-in   | Message on the sheet for a minor update                  |
| `patchReleaseNote`        | built-in   | Message on the sheet for a patch update                  |
| `onMajorUpdate`           | `null`     | Your own major prompt, instead of the built-in screen    |
| `onMinorUpdate`           | `null`     | Your own minor prompt, instead of the built-in sheet     |
| `onPatchUpdate`           | `null`     | Your own patch prompt, instead of the built-in sheet     |

### Release notes

Each prompt ships with a sensible default message, so you don't have to pass anything. Override any
of the three to match your tone:

```dart
VersionSentryWidget(
  majorReleaseNote: 'This version is required to keep using the app.',
  minorReleaseNote: 'New features are waiting — update when you get a moment.',
  patchReleaseNote: 'A few fixes are ready. This one is quick.',
  child: const MyApp(),
)
```

One note per update type: major, minor and patch each have their own. The prompts show these fixed
messages rather than the store's own release notes, which keeps the wording under your control; the
store's notes are still available from `VersionSentryInfo.releaseNotes` if you want them.

The built-in screens take their colours, fonts and icon from your app's `Theme`, so they match
without any configuration.

### Your own UI

**If `onMajorUpdate`, `onMinorUpdate` or `onPatchUpdate` is not null, the built-in UI for that type is
never shown.** The callback is yours to handle however you want, and it does **not** depend on
`showMajorUpdate`, `showMinorUpdate` or `showPatchUpdate` — those three flags only control the
built-in screens that ship with the package.

So `showPatchUpdate: false` with an `onPatchUpdate` handler still calls your handler: the flag
switched off *our* patch sheet, not your code.

Each handler hands you a `BuildContext` and the `VersionSentryInfo`, and you present it however you
like — push a route, open a bottom sheet, show a dialog:

```dart
VersionSentryWidget(
  /// A blocking route of your own.
  onMajorUpdate: (context, info) => Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => MyForcedUpdateScreen(info: info)),
  ),

  /// Your own sheet.
  onMinorUpdate: (context, info) => showModalBottomSheet(
    context: context,
    builder: (_) => MyUpdateSheet(info: info),
  ),

  /// Patch updates are silent by default — a handler still reaches you.
  onPatchUpdate: (context, info) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text('Version ${info.storeVersion} is available')),
  ),

  child: const MyApp(),
)
```

`info` is the same `VersionSentryInfo` that `VersionSentry.versionSentryInfo()` returns:
`currentVersion`, `storeVersion`, the `isMajorUpdate` / `isMinorUpdate` / `isPatchUpdate` flags,
`releaseNotes` from the store, and `storeUrl`. To send the user to the store, open `storeUrl` — for
example with `launchUrl(Uri.parse(info.storeUrl), mode: LaunchMode.externalApplication)` from
`url_launcher`. Dismissing your own route or sheet is up to you.

The full matrix, per update type:

| Handler  | Flag    | Result                            |
|----------|---------|-----------------------------------|
| set      | `true`  | Your UI                           |
| set      | `false` | Your UI                           |
| `null`   | `true`  | The built-in screen               |
| `null`   | `false` | Nothing is shown                  |

Two rules carry over unchanged: the largest moved number still wins, so a 1.0.0 -> 2.1.1 release
calls `onMajorUpdate` only; and `minorUpdateReminder` / `patchUpdateReminder` still throttle the
minor and patch handlers, so yours fires at most once per interval. Pass `Duration.zero` to be called on every launch. Major
handlers are never throttled.

-----

## Android background update

> **Android only.** `androidBackgroundUpdate` has no effect on iOS — Apple provides no API for an app to install its
> own update. On iOS the prompts always show and **Update** opens the App Store.

With `androidBackgroundUpdate: true` — the default — `VersionSentryWidget` asks Play for an update at
launch. If there is one, Play shows its own **Update available** dialog; once accepted the update is
**downloaded in the background and installed as soon as the download finishes** (the app restarts
into the new version). Version Sentry adds no UI of its own.

![android_background_update](https://raw.githubusercontent.com/abubakar955786/version_sentry/main/screenshots/android_background_update.png)

While Play offers an update, it is the only popup: minor and patch prompts are skipped even if the user
declines Play's dialog, and `androidBackgroundUpdateReminder` (default 12 hours) decides when Play's
dialog may show again. A **major** update still takes priority when it is shown — see
[When each prompt shows](#when-each-prompt-shows).

If Play has no update to offer, the normal prompts show instead and **Update** opens the store page.
Set `androidBackgroundUpdate: false` to always use the prompts.

> **Upgrading from a 2.0.0 beta:** `autoUpdate` (beta.6) is renamed `androidBackgroundUpdate`, and
> `updateReminder` is split into `minorUpdateReminder`, `patchUpdateReminder` and
> `androidBackgroundUpdateReminder`.

It uses Google Play's official in-app update API, so it stays within Play policy.

**Requirements and limits, please read:**

- **Android only.** iOS provides no API for an app to install its own update, and App Store guideline
  2.5.2 forbids it. `VersionSentryAutoUpdate.isSupported` is `false` there.
- **The app must be installed from Google Play.** Play compares against the version live on Play, so a
  local `flutter run` build always reports no update available. Test through
  [internal app sharing](https://play.google.com/console/internal-app-sharing/) or an internal
  testing track.
- **Android 5.0 (API 21) or higher.**
- **Play shows its own confirmation dialog** before downloading. A completely silent update is not
  possible, by design.
- **The install restarts the app** without asking, the moment the download finishes.
- `start()` returns `false` if the in-app flow can't start; open `info.storeUrl` yourself in that case.

### Driving it yourself

`VersionSentryAutoUpdate` is a standalone API that reports the status and percentage, and installs on
demand. Use it with `androidBackgroundUpdate: false` to run the flow yourself, or just listen to `progress` to
observe the widget's background update. Subscribe in `initState` and cancel in `dispose`:

```dart
import 'package:version_sentry/auto_update/version_sentry_auto_update.dart';
import 'package:version_sentry/auto_update/version_sentry_update_progress.dart';
import 'package:version_sentry/version_sentry.dart';

/// Subscribe BEFORE starting, or you'll miss the first ticks.
VersionSentryAutoUpdate.progress.listen((progress) {
  print(progress.status.name); // pending, downloading, downloaded, installing, installed…
  print(progress.percent);     // 0–100, or null while indeterminate
  print(progress.label);        // 'Downloading… 42%'

  if (progress.status.isReadyToInstall) {
    VersionSentryAutoUpdate.completeInstall(); // installs and restarts the app
  }
});

final info = await VersionSentry.versionSentryInfo();

if (info?.needsUpdate ?? false) {
  await VersionSentryAutoUpdate.start();
}
```

**The status flow**

```
pending → downloading → downloaded → installing → installed
             │              │
             └──────────────┴────→ failed / canceled
```

| Status            | What it means                                                       |
|-------------------|---------------------------------------------------------------------|
| `pending`         | Play accepted the request and is about to download                  |
| `downloading`     | Bytes arriving — the only status with a real `percent`              |
| `downloaded`      | Finished, waiting for `completeInstall()`                           |
| `installing`      | `completeInstall()` was called, Play is applying the update         |
| `installed`       | Applied; the app restarts into the new version                      |
| `failed`          | Play could not complete the update                                  |
| `canceled`        | The user dismissed Play's dialog                                    |

`percent` is `null` whenever the total size isn't known — Play only reports a total while the status
is `downloading`. Show an indeterminate spinner in that case rather than a 0% bar; `progress.fraction`
is `null` for exactly the same reason and feeds straight into `LinearProgressIndicator(value: …)`.

| Member                        | Purpose                                                        |
|-------------------------------|----------------------------------------------------------------|
| `isSupported`                 | `true` only on Android                                         |
| `isUpdateAvailable()`         | Whether Play has an update for this app                        |
| `check()`                     | Raw Play details: version code, staleness days, priority       |
| `progress`                    | Broadcast stream of status + percentage                        |
| `start()`                     | Background download, keeps the app usable                      |
| `startImmediate()`            | Play's own blocking full-screen flow, no custom progress       |
| `completeInstall()`           | Installs a finished download and restarts                      |

> Play's availability check is its own answer and is **independent** of the store version Version
> Sentry scrapes. The two can disagree briefly while a release rolls out.

-----

-----

## Check for App Updates Programmatically

You can also get version details and use them according to your requirement:

```dart
import 'package:version_sentry/version_sentry.dart';
import 'package:version_sentry/version_sentry_info.dart';

void main() async {
  VersionSentryInfo? versionSentryInfo = await VersionSentry.versionSentryInfo();

  print(versionSentryInfo?.currentVersion); // 1.0.0
  print(versionSentryInfo?.storeVersion);   // 1.4.20
  print(versionSentryInfo?.needsUpdate);    // true
  print(versionSentryInfo?.isMajorUpdate);  // false
  print(versionSentryInfo?.isMinorUpdate);  // true
  print(versionSentryInfo?.isPatchUpdate);  // true
  print(versionSentryInfo?.releaseNotes);   // Improve Design
  print(versionSentryInfo?.packageName);    // com.example.example
  print(versionSentryInfo?.platform);       // iOS
  print(versionSentryInfo?.storeUrl);       // https://apps.apple.com/app/id123456789
}
```

`versionSentryInfo()` never throws on a network or parsing failure — it returns an object with
`storeVersion: '0.0.0'` and every flag `false`, so a store outage can't crash your app.

-----

## The reminder interval

Each throttled prompt has its own interval and its own `SharedPreferences` timestamp:

| Parameter                         | Default    | Throttles                                  |
|-----------------------------------|------------|--------------------------------------------|
| `minorUpdateReminder`             | `12 hours` | Minor sheet and `onMinorUpdate`            |
| `patchUpdateReminder`             | `12 hours` | Patch sheet and `onPatchUpdate`            |
| `androidBackgroundUpdateReminder` | `12 hours` | Play's update dialog (Android)             |

Major updates are mandatory, so they prompt on every launch regardless.

The minor and patch reminders apply to `onMinorUpdate` and `onPatchUpdate` handlers as well, so a custom prompt is throttled
the same way the built-in sheet is. Pass `Duration.zero` if you want to be called on every launch and
handle the cadence yourself.

-----

Features
--------
1. Fetches the latest version from the Play Store (Android) or App Store (iOS)
2. Provides information about the current version, store version, and update requirements
3. Looks the app up in the device's own storefront and language, taken from the OS locale
4. Separate prompts for major, minor and patch updates, each individually switchable
5. Background download and install on Android (`androidBackgroundUpdate`), with only Play's own dialog
6. Update button opens the Play Store or App Store; `VersionSentryAutoUpdate` exposes live status and
   download percentage
7. Built-in screens that follow your app's `Theme`, with overridable release notes
