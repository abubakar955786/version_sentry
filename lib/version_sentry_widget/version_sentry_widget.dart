import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:version_sentry/auto_update/version_sentry_auto_update.dart';
import 'package:version_sentry/auto_update/version_sentry_update_progress.dart';
import 'package:version_sentry/version_sentry.dart';
import 'package:version_sentry/version_sentry_info.dart';
import 'package:version_sentry/version_sentry_widget/bottom_sheet.dart';
import 'package:version_sentry/version_sentry_widget/major_update_screen.dart';
import 'package:version_sentry/version_sentry_widget/version_sentry_update_request.dart';

/// Shows your own prompt for one update type.
///
/// You own the presentation: push a route, open a bottom sheet, show a dialog,
/// or render nothing at all. [info] carries both versions, the update flags
/// and `storeUrl` — open that to send the user to the Play Store or App Store.
typedef VersionSentryUpdateHandler = void Function(
  BuildContext context,
  VersionSentryInfo info,
);

/// Wraps [child] and prompts for an update when the store has a newer version.
///
/// Which prompt appears depends on which number of `major.minor.patch` moved:
///
/// | Bump  | Prompt                   | Flag              | Default | Override        | Reminder              |
/// |-------|--------------------------|-------------------|---------|-----------------|-----------------------|
/// | major | blocking full-screen     | [showMajorUpdate] | `true`  | [onMajorUpdate] | none — every launch   |
/// | minor | dismissible bottom sheet | [showMinorUpdate] | `true`  | [onMinorUpdate] | [minorUpdateReminder] |
/// | patch | dismissible bottom sheet | [showPatchUpdate] | `false` | [onPatchUpdate] | [patchUpdateReminder] |
///
/// Minor and patch share the same sheet; only the message differs
/// ([minorReleaseNote] vs [patchReleaseNote]).
///
/// A release can move more than one number at once, in which case the largest
/// wins: 1.0.0 -> 2.1.1 is one major update, not three prompts.
///
/// At most one prompt shows per launch, chosen in this order:
///
/// 1. **Major** — if [onMajorUpdate] is set or [showMajorUpdate] is on. A
///    major update can't be skipped, so it wins even over
///    [androidBackgroundUpdate].
/// 2. **Android background update** — with [androidBackgroundUpdate] on and
///    Play offering an update, Play's own dialog shows and the update
///    downloads in the background. Minor and patch prompts are skipped, even
///    when [androidBackgroundUpdateReminder] holds Play's dialog back or the
///    user declines it.
/// 3. **Minor / patch** — iOS, `androidBackgroundUpdate: false`, or a build
///    Play has no update for. Tapping Update opens the Play Store or App
///    Store page.
///
/// Pass a handler to show your own UI for that type. A handler takes over
/// outright — the built-in screen isn't shown, and the `show*` flag for that
/// type no longer applies, since the flags only gate the built-in screens.
///
/// ```dart
/// VersionSentryWidget(
///   androidBackgroundUpdate: true, // Android: Play's dialog + background download
///   showMajorUpdate: true,
///   showMinorUpdate: true,
///   showPatchUpdate: false,
///   minorUpdateReminder: const Duration(hours: 12),
///   patchUpdateReminder: const Duration(hours: 12),
///   androidBackgroundUpdateReminder: const Duration(hours: 12),
///   child: const MyApp(),
/// )
/// ```
class VersionSentryWidget extends StatefulWidget {
  /// The app this widget wraps. Rendered unchanged, with prompts shown over it.
  final Widget child;

  /// Android only: let Play download and install the update in the background.
  ///
  /// When Play has an update for this app, Play shows its own "Update
  /// available" dialog; once accepted the update downloads while the app stays
  /// usable and installs as soon as it finishes, which restarts the app. This
  /// package adds no UI of its own.
  ///
  /// While Play offers an update, minor and patch prompts never show — not
  /// even when [androidBackgroundUpdateReminder] holds Play's dialog back or
  /// the user declines it — so only one popup ever appears. A major update
  /// still takes priority when it is shown (see [showMajorUpdate] and
  /// [onMajorUpdate]).
  ///
  /// If Play has no update (always the case for builds not installed from
  /// Play), the normal prompts show instead. Ignored on iOS, where Apple
  /// provides no such API.
  final bool androidBackgroundUpdate;

  /// Show the blocking full-screen prompt when the major number moves.
  final bool showMajorUpdate;

  /// Show the bottom sheet when the minor number moves.
  final bool showMinorUpdate;

  /// Show the bottom sheet when only the patch number moves.
  ///
  /// It is the same sheet as for minor updates, carrying [patchReleaseNote].
  ///
  /// Off by default: bug-fix releases rarely justify interrupting the user.
  final bool showPatchUpdate;

  /// How long to wait before prompting again for a minor update.
  ///
  /// Also throttles [onMinorUpdate]. Pass `Duration.zero` to prompt on every
  /// launch. Major updates are never throttled.
  final Duration minorUpdateReminder;

  /// How long to wait before prompting again for a patch update.
  ///
  /// Also throttles [onPatchUpdate]. Pass `Duration.zero` to prompt on every
  /// launch.
  final Duration patchUpdateReminder;

  /// How long to wait before showing Play's update dialog again on Android.
  ///
  /// Only applies with [androidBackgroundUpdate] on. While it holds the dialog
  /// back, no minor or patch prompt shows in its place.
  final Duration androidBackgroundUpdateReminder;

  /// The message shown on the major-update screen.
  final String majorReleaseNote;

  /// The message shown on the update sheet for a minor update.
  final String minorReleaseNote;

  /// The message shown on the update sheet for a patch update.
  ///
  /// Only ever seen when [showPatchUpdate] is on and [onPatchUpdate] is null.
  final String patchReleaseNote;

  /// Shows your own major-update UI instead of the built-in blocking screen.
  ///
  /// When set it is called on every launch that finds a major update, and
  /// [showMajorUpdate] is not consulted — the flag only gates the built-in
  /// screen. Major updates are never throttled, and win over
  /// [androidBackgroundUpdate].
  final VersionSentryUpdateHandler? onMajorUpdate;

  /// Shows your own minor-update UI instead of the built-in bottom sheet.
  ///
  /// When set it is called instead of the sheet, and [showMinorUpdate] is not
  /// consulted. [minorUpdateReminder] still applies, so the handler fires at
  /// most once per interval — pass `Duration.zero` to be called every launch.
  final VersionSentryUpdateHandler? onMinorUpdate;

  /// Shows your own patch-update UI instead of the built-in bottom sheet.
  ///
  /// When set it is called instead of the sheet, and [showPatchUpdate] is not
  /// consulted — so a handler reaches you even though patch prompts are off by
  /// default. Throttled by [patchUpdateReminder].
  final VersionSentryUpdateHandler? onPatchUpdate;

  const VersionSentryWidget({
    super.key,
    required this.child,
    this.androidBackgroundUpdate = true,
    this.showMajorUpdate = true,
    this.showMinorUpdate = true,
    this.showPatchUpdate = false,
    this.minorUpdateReminder = const Duration(hours: 12),
    this.patchUpdateReminder = const Duration(hours: 12),
    this.androidBackgroundUpdateReminder = const Duration(hours: 12),
    this.majorReleaseNote =
        'This update is required to keep using the app. Please update to the '
        'latest version to continue.',
    this.minorReleaseNote =
        'A new version is available with improvements and new features. Update '
        'now for the best experience.',
    this.patchReleaseNote =
        'This release fixes a few bugs and improves stability. Updating only '
        'takes a moment.',
    this.onMajorUpdate,
    this.onMinorUpdate,
    this.onPatchUpdate,
  });

  @override
  State<VersionSentryWidget> createState() => _VersionSentryWidgetState();
}

class _VersionSentryWidgetState extends State<VersionSentryWidget> {
  /// Last-shown timestamps, one per throttled prompt.
  static const String _minorShownKey = 'version_sentry_minor_last_shown';
  static const String _patchShownKey = 'version_sentry_patch_last_shown';
  static const String _backgroundShownKey =
      'version_sentry_android_background_last_shown';

  StreamSubscription<VersionSentryUpdateProgress>? _autoUpdateSubscription;

  @override
  void initState() {
    super.initState();

    if (_isSupportedPlatform) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _check());
    }
  }

  bool get _isSupportedPlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  void dispose() {
    _autoUpdateSubscription?.cancel();
    super.dispose();
  }

  Future<void> _check() async {
    final useBackground =
        widget.androidBackgroundUpdate && VersionSentryAutoUpdate.isSupported;

    /// The store scrape and Play's own check are independent; run them together.
    final results = await Future.wait<Object?>([
      VersionSentry.versionSentryInfo(),
      if (useBackground) VersionSentryAutoUpdate.isUpdateAvailable(),
    ]);
    if (!mounted) return;

    final info = results[0] as VersionSentryInfo?;
    final playHasUpdate = useBackground && results[1] == true;
    final type = (info != null && info.needsUpdate) ? _resolveType(info) : null;

    /// 1. Major can't be skipped, so it wins over the background update.
    if (type == VersionSentryUpdateType.major && _wantsPrompt(type!)) {
      _present(_requestFor(info!, type));
      return;
    }

    /// 2. Android background update. While Play offers one, it is the only
    /// popup: minor and patch stay quiet even if it is throttled or declined.
    if (playHasUpdate) {
      if (!await _readyToShow(
        _backgroundShownKey,
        widget.androidBackgroundUpdateReminder,
      )) {
        return;
      }
      await _rememberShown(_backgroundShownKey);
      if (!mounted) return;
      await _startBackgroundUpdate();
      return;
    }

    /// 3. Minor / patch.
    if (type == null || type == VersionSentryUpdateType.major) return;
    if (!_wantsPrompt(type)) return;

    final (key, reminder) = switch (type) {
      VersionSentryUpdateType.minor => (
        _minorShownKey,
        widget.minorUpdateReminder,
      ),
      _ => (_patchShownKey, widget.patchUpdateReminder),
    };
    if (!await _readyToShow(key, reminder)) return;
    await _rememberShown(key);
    if (!mounted) return;

    _present(_requestFor(info!, type));
  }

  /// A handler owns its prompt outright, so the show* flags only decide
  /// whether the built-in screen appears.
  bool _wantsPrompt(VersionSentryUpdateType type) =>
      _handlerFor(type) != null || _builtInEnabled(type);

  /// Starts Play's flexible update and installs once the download finishes.
  ///
  /// Play shows its own dialog first; returns false if the user declined it.
  Future<bool> _startBackgroundUpdate() async {
    /// Subscribe before starting so no tick is missed.
    _autoUpdateSubscription?.cancel();
    _autoUpdateSubscription = VersionSentryAutoUpdate.progress.listen((
      progress,
    ) {
      final status = progress.status;

      if (status.isReadyToInstall) {
        VersionSentryAutoUpdate.completeInstall(); // installs and restarts
      }
      if (status == VersionSentryUpdateStatus.installed ||
          status == VersionSentryUpdateStatus.failed ||
          status == VersionSentryUpdateStatus.canceled) {
        _autoUpdateSubscription?.cancel();
        _autoUpdateSubscription = null;
      }
    });

    final started = await VersionSentryAutoUpdate.start();
    if (!started) {
      await _autoUpdateSubscription?.cancel();
      _autoUpdateSubscription = null;
      debugPrint('VersionSentry: background update declined or not started');
    }
    return started;
  }

  /// The largest moved number wins. A smaller bump never shows in its place —
  /// a 1.0.0 -> 2.1.1 release is one major update, not three prompts.
  VersionSentryUpdateType? _resolveType(VersionSentryInfo info) {
    if (info.isMajorUpdate) return VersionSentryUpdateType.major;
    if (info.isMinorUpdate) return VersionSentryUpdateType.minor;
    if (info.isPatchUpdate) return VersionSentryUpdateType.patch;
    return null;
  }

  /// The host app's handler for this type, if it passed one.
  VersionSentryUpdateHandler? _handlerFor(VersionSentryUpdateType type) {
    return switch (type) {
      VersionSentryUpdateType.major => widget.onMajorUpdate,
      VersionSentryUpdateType.minor => widget.onMinorUpdate,
      VersionSentryUpdateType.patch => widget.onPatchUpdate,
    };
  }

  /// Whether the built-in screen for this type is switched on.
  bool _builtInEnabled(VersionSentryUpdateType type) {
    return switch (type) {
      VersionSentryUpdateType.major => widget.showMajorUpdate,
      VersionSentryUpdateType.minor => widget.showMinorUpdate,
      VersionSentryUpdateType.patch => widget.showPatchUpdate,
    };
  }

  /// Hands the prompt to the host app's handler, or shows the built-in screen.
  void _present(VersionSentryUpdateRequest request) {
    final handler = _handlerFor(request.type);

    if (handler != null) {
      handler(context, request.info);
      return;
    }

    switch (request.type) {
      case VersionSentryUpdateType.major:
        _showMajorScreen(request);

      /// Minor and patch share one sheet; the request carries the right note.
      case VersionSentryUpdateType.minor:
      case VersionSentryUpdateType.patch:
        _showSheet(request);
    }
  }

  VersionSentryUpdateRequest _requestFor(
    VersionSentryInfo info,
    VersionSentryUpdateType type,
  ) {
    final isMajor = type == VersionSentryUpdateType.major;

    return VersionSentryUpdateRequest(
      type: type,
      info: info,
      releaseNote: switch (type) {
        VersionSentryUpdateType.major => widget.majorReleaseNote,
        VersionSentryUpdateType.minor => widget.minorReleaseNote,
        VersionSentryUpdateType.patch => widget.patchReleaseNote,
      },
      onUpdate: () => _openStore(info),
      onDismiss: isMajor ? () {} : _dismiss,
    );
  }

  void _dismiss() {
    if (!mounted) return;
    Navigator.of(context).maybePop();
  }

  void _showMajorScreen(VersionSentryUpdateRequest request) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VersionSentryMajorUpdateScreen(request: request),
      ),
    );
  }

  /// Opens the update sheet shared by minor and patch updates.
  void _showSheet(VersionSentryUpdateRequest request) {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.6,
      ),
      builder: (_) => VersionSentryUpdateSheet(request: request),
    );
  }

  /// Sends the user to the Play Store or App Store page.
  Future<void> _openStore(VersionSentryInfo info) async {
    final uri = Uri.tryParse(info.storeUrl);

    if (info.storeUrl.isEmpty || uri == null) {
      debugPrint('VersionSentry: no usable store URL for ${info.packageName}');
      return;
    }

    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened) debugPrint('VersionSentry: could not open $uri');
    } catch (e) {
      debugPrint('VersionSentry: could not open $uri — $e');
    }
  }

  Future<void> _rememberShown(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(key, DateTime.now().millisecondsSinceEpoch);
  }

  Future<bool> _readyToShow(String key, Duration reminder) async {
    final prefs = await SharedPreferences.getInstance();
    final last = prefs.getInt(key) ?? 0;
    final nextAllowed = DateTime.fromMillisecondsSinceEpoch(last).add(reminder);

    return !nextAllowed.isAfter(DateTime.now());
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
