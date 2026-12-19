# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

`version_sentry` is a published pub.dev Flutter **plugin** (not an app). It checks the live store
version of the host app against its installed version, prompts the user to update, and on Android can
download and install the update in-app via Play's in-app update API. Current version: see
`pubspec.yaml` / `CHANGELOG.md`.

It became a plugin (from a pure-Dart package) in 2.0.0. `pubspec.yaml` declares `android` (native
Kotlin) and, since 2.0.2, `ios` as Dart-only (`dartPluginClass: VersionSentry`, whose
`registerWith()` is a no-op) so pub.dev lists both platforms — pub.dev derives the platform tags from
that list. There is deliberately **no iOS native code**: Apple provides no API for an app to install
its own update, and guideline 2.5.2 forbids it, so iOS always falls back to opening the store page.

**Minimum toolchain: Dart 3.13 / Flutter 3.47** (`environment:` in `pubspec.yaml`). The floor is set
by dependencies, not by the plugin's own code: `material_ui` 1.13 needs Flutter 3.47, built-in
Kotlin needs 3.44 and `package_info_plus` 10 needs 3.38.1. Raise it whenever a dependency bump raises
theirs. `material_ui` is deliberately `^1.13.0`, not `^1.14.0`, so keep it at `^1.13.0` and don't use
1.14-only API.

**Android build (since 2.0.3):** `android/build.gradle` uses AGP 9 built-in Kotlin — it must not
apply `kotlin-android` or put KGP on the classpath (Flutter warns about plugins that do). Kotlin
settings go in the top-level `kotlin { compilerOptions { ... } }` block. `compileSdk` is 36 because
`package_info_plus` 10 requires it (`checkDebugAarMetadata` fails below that); Java/JVM target 17;
`minSdkVersion 21`. The example app is on AGP 9.3.1 / Gradle 9.5.0 with `android.builtInKotlin=true`;
Flutter's own app template ships `builtInKotlin=false`, so check both modes after Gradle changes.

## Commands

Run from the repo root for the plugin, and from `example/` for the demo app.

```bash
flutter pub get                      # deps (run in both . and example/)
flutter analyze                      # lint (flutter_lints via analysis_options.yaml)
flutter test                         # Dart/widget tests
flutter test test/version_sentry_test.dart --plain-name 'test name'   # single test
flutter pub publish --dry-run        # pre-publish validation
flutter pub outdated                 # material_color_utilities / test_api are pinned by the SDK

cd example && flutter build apk --debug   # the only thing that compiles the Kotlin
cd example && flutter run                 # drive the plugin on a real device
```

`flutter analyze` and `flutter test` never touch `android/`. **The Kotlin only compiles during an
Android build**, so run `flutter build apk --debug` in `example/` after touching
`android/src/main/kotlin/`. That build needs network access for the Gradle distribution, the Android
Gradle Plugin and the Play library. Both `analysis_options.yaml` files exclude `build/**` and the
platform folders, so the analyzer covers Dart sources only.

Store lookups only work on Android/iOS — `VersionSentry.versionSentryInfo` throws on other platforms,
and `VersionSentryWidget` checks `defaultTargetPlatform` before doing anything. Use a device or
emulator, not Chrome/desktop.

## Architecture

Four layers, each usable on its own:

1. **`lib/network_manager/network_manager.dart`** — platform-branching store lookup. iOS uses the
   iTunes Lookup API (`itunes.apple.com/lookup`, JSON). Android **scrapes the HTML of the Play Store
   listing page** and extracts version + release notes with the regexes at the top of the class. Both
   return a plain `Map` with `storeUrl` / `storeVersion` / `releaseNotes`, and return `null` (after a
   one-line `debugPrint`) on any failure rather than throwing. A cache-busting `timestamp` query param is sent
   on every request.
2. **`lib/version_sentry.dart`** — `VersionSentry.versionSentryInfo()`: reads the installed version via
   `package_info_plus`, calls `NetworkManager`, compares with `Version.parse` from the `version`
   package, and returns an immutable `VersionSentryInfo` (`lib/version_sentry_info.dart`). It never
   throws past the platform check — on error it returns an info object full of defaults
   (`storeVersion: '0.0.0'`, all flags false).
3. **`lib/auto_update/`** — the Android in-app update path, independent of layers 1–2.
   `VersionSentryAutoUpdate` wraps a method channel (`version_sentry/auto_update`: check / start /
   startImmediate / completeInstall) and an event channel
   (`version_sentry/auto_update_progress`), backed by
   `android/src/main/kotlin/com/versionsentry/VersionSentryPlugin.kt`. Platform events become
   `VersionSentryUpdateProgress` (status + byte counters + derived percentage).
4. **`lib/version_sentry_widget/`** — the drop-in UI. `VersionSentryWidget` renders `child` unchanged
   and, in a post-frame callback, runs the check and picks one prompt:
   - **major** → a pushed route holding the blocking `VersionSentryMajorUpdateScreen`
   - **minor** and **patch** → `showModalBottomSheet` holding the same `VersionSentryUpdateSheet`;
     only the release note differs (`minorReleaseNote` / `patchReleaseNote`)
   - **One popup per launch.** `_check` runs the store scrape and (with `androidBackgroundUpdate`
     on Android) Play's `isUpdateAvailable()` in parallel, then picks in order: (1) **major**, if
     `onMajorUpdate` is set or `showMajorUpdate` is on — it wins even over the background update;
     (2) **Android background update**, if Play has one — `_startBackgroundUpdate` starts the
     flexible flow (Play shows its own dialog) and calls `completeInstall()` on `downloaded`;
     (3) **minor / patch**. Once Play reports an update, step 3 never runs, even if
     `androidBackgroundUpdateReminder` throttles Play's dialog or the user declines it. That is
     deliberate, so two update popups never stack. A major that isn't shown falls through to step 2,
     never to step 3. There is deliberately no progress UI in the package; apps listen to
     `VersionSentryAutoUpdate.progress` themselves.
   - The README's **When each prompt shows** section (ordered list plus one combined table) is the
     user-facing contract for `_check`: update it in the same change whenever the order, the flags
     or the reminders change. The README is kept deliberately short, with the Android background
     update last; put detail in dartdoc, not the README.
   - Update on either screen always opens the store page (`_openStore`).
   - `VersionSentryWidget` has no styling hooks — the screens read the host app's `Theme`, and the
     two release-note strings are the only text knobs. Resist re-adding per-colour/per-style
     parameters; that was tried and cut back on purpose. Customisation goes through
     `onMajorUpdate` / `onMinorUpdate` / `onPatchUpdate` instead: a handler is handed the
     `VersionSentryInfo` (not the request) and replaces that type's built-in screen outright, so the
     `show*` flag for it no longer applies — the flags gate only the built-in screens. The
     largest-bump rule and the minor/patch reminders still apply to handlers (major excepted).

### Things worth knowing before editing

- **Play Store scraping is the fragile part.** The `_versionRegex` / `_releaseRegex` patterns in
  `NetworkManager` match Google's obfuscated inline JSON and break whenever Google changes the page.
  Most pre-2.0 CHANGELOG entries are fixes here. Changes need a real Android device check — there is no
  test coverage for them.
- **Two independent sources of truth.** Layers 1–2 scrape the store version; Play's in-app update API
  (layer 3) decides availability itself and ignores the scraped value. They can disagree while a
  release rolls out. `VersionSentryWidget` uses the scrape only to spot a major update (which
  beats Play) and to pick the minor/patch prompt when Play has no update.
- **The in-app update flow cannot be tested from this repo.** Play only serves updates to builds
  installed from Google Play, compared against the version live on Play. A local `flutter run` build
  always reports no update available; it needs internal app sharing or an internal testing track.
- **`totalBytesToDownload` is only defined while the status is `downloading`.** So
  `VersionSentryUpdateProgress.fraction` and `.percent` are nullable by design, and null means
  "indeterminate", not zero. Don't "fix" this by defaulting to 0.
- **Update flags are not mutually exclusive.** `isMajorUpdate` / `isMinorUpdate` / `isPatchUpdate` are
  each a direct component comparison, so a 1.0.0 → 2.1.1 bump sets all three. `_resolveType()` in the
  widget takes the largest and returns, so exactly one prompt shows; a disabled flag means no prompt
  rather than falling through to a smaller type.
- **Reminder throttling** lives in `VersionSentryWidget`, not in `VersionSentry`. Each throttled
  prompt has its own `SharedPreferences` int key holding its last-shown timestamp, gated by its own
  duration: `version_sentry_minor_last_shown` (`minorUpdateReminder`),
  `version_sentry_patch_last_shown` (`patchUpdateReminder`) and
  `version_sentry_android_background_last_shown` (`androidBackgroundUpdateReminder`). Major updates
  deliberately have no reminder. The pre-beta.7 key `version_sentry_current_date_time` is no longer
  read.
- **Naming:** the widget parameter is `androidBackgroundUpdate` (renamed from `autoUpdate` in
  2.0.0-beta.7). The layer-3 class kept its name, `VersionSentryAutoUpdate`.
- **The library file exports nothing.** `lib/version_sentry.dart` declares `library version_sentry` and
  only defines the `VersionSentry` class, so consumers import deep paths
  (`package:version_sentry/version_sentry_info.dart`,
  `package:version_sentry/auto_update/version_sentry_auto_update.dart`,
  `package:version_sentry/version_sentry_widget/version_sentry_widget.dart`) — see
  `example/lib/main.dart`. Adding exports is a public-API change; keep the deep paths working.
- **`VersionSentryUpdateRequest` is internal plumbing**, not a public extension point: it bundles
  what the two built-in screens need: type, info, release note, `onUpdate` (opens the store) and
  `onDismiss`.
- **The widget never shows the store's release notes.** It shows `majorReleaseNote`,
  `minorReleaseNote` or `patchReleaseNote` — one per update type.
  `VersionSentryInfo.releaseNotes` still carries the scraped notes for programmatic use.
- **Logging: short `debugPrint` messages only, no stack traces.** Failures log one useful line
  (app not found on the store, unsupported platform, non-200 status, network error, Play update
  check failed, store page couldn't open) and then return `null` / `false` / the default
  `VersionSentryInfo`. Keep those messages; don't add `debugPrintStack` or multi-line dumps — host
  apps see this output in their own console. The `PlayCore` / `AppUpdateService` lines in logcat
  come from Google's Play library itself, not from this package, and can't be silenced from here.
- **Tests cover only what runs without a device:** `VersionSentryInfo` serialization and update-type
  precedence, the status/percentage model, `VersionSentryButtonWidget` and
  `VersionSentryUpdateSheet`. The widget's own handler/flag routing isn't covered — it sits
  behind `VersionSentry.versionSentryInfo()`, which throws on the host VM.
  `VersionSentry.versionSentryInfo()` throws on the host VM (neither Android nor iOS) and the method
  channels aren't registered there, so neither can be unit-tested as written — verify on a device.
- **Material imports are mid-migration.** Since Flutter 3.47, `package:flutter/material.dart` and
  `package:flutter/cupertino.dart` are deprecated in favour of the `material_ui` / `cupertino_ui`
  packages. Only `version_sentry_widget.dart` imports `package:material_ui/material_ui.dart` so far;
  the other screens, `network_manager.dart`, `version_sentry.dart`, the tests and the example still
  use the framework imports, which `flutter analyze` reports as `deprecated_member_use` infos.
  `cupertino_ui` is not a dependency yet: add it before switching any cupertino import.
- **Build artifacts are committed** (23 files under `build/` and `.dart_tool/`, plus
  `.flutter-plugins-dependencies`) and there is no root `.gitignore`, so builds leave untracked
  noise and `flutter clean` shows them all as deleted. Stage files explicitly.

## Publishing

Bump `version:` in `pubspec.yaml` and add a `CHANGELOG.md` entry in the same change — pub.dev scoring
depends on both. README screenshots are served from raw GitHub URLs on `main`, so images must be
committed before a release. Work happens on `dev` and is merged into `main` for each stable
release; a screenshot needed sooner has to be committed to `main` on its own. Every published
version's README keeps pointing at `main`, so deleting or renaming a screenshot breaks images on
older pub.dev pages. That trade-off was accepted after 2.0.0: `patch_update.png` and
`screenshot.png` were removed, so 1.x and beta pages show broken images. Ask before removing
another.

2.0.0 is stable (released from `main` after merging `dev`). Betas used `2.0.0-beta.N`, which pub.dev
never treats as `latest`. Release flow: `flutter analyze && flutter test`,
`flutter pub publish --dry-run`, then `flutter pub publish` (asks for confirmation; `--force` skips
it). A published version can't be overwritten or deleted, only retracted within 7 days, so check
the version number first. Commit and push to `main` around the release so the README's screenshot
links resolve.
