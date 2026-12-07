import 'package:flutter/widgets.dart';
import 'package:version_sentry/version_sentry_info.dart';

/// Which part of the semantic version moved.
///
/// For `1.2.3`: `1` is the major, `2` the minor, `3` the patch. A single
/// release can move more than one of them, in which case the largest wins —
/// 1.0.0 -> 2.1.1 is a [major] update, not three separate ones.
enum VersionSentryUpdateType {
  /// Left number moved. Breaking or mandatory; shown full-screen and blocking.
  major,

  /// Middle number moved. New features; shown as a dismissible bottom sheet.
  minor,

  /// Right number moved. Bug fixes; silent by default.
  patch,
}

/// Shows your own prompt for one update type.
///
/// You own the presentation: push a route, open a bottom sheet, show a dialog,
/// or render nothing at all. [request] carries the version pair, the release
/// note and the `onUpdate` / `onDismiss` callbacks, so a custom screen opens
/// the store the same way the built-in ones do.
typedef VersionSentryUpdateHandler = void Function(
  BuildContext context,
  VersionSentryUpdateRequest request,
);

/// The state of one update prompt, handed to the built-in screens.
class VersionSentryUpdateRequest {
  /// Which number in the version moved.
  final VersionSentryUpdateType type;

  /// Installed vs store version, and the store URL.
  final VersionSentryInfo info;

  /// The note to show, from `majorReleaseNote`, `minorReleaseNote` or
  /// `patchReleaseNote`.
  final String releaseNote;

  /// Opens the Play Store or App Store page for this app.
  final Future<void> Function() onUpdate;

  /// Closes the prompt. A no-op for [VersionSentryUpdateType.major].
  final VoidCallback onDismiss;

  const VersionSentryUpdateRequest({
    required this.type,
    required this.info,
    required this.releaseNote,
    required this.onUpdate,
    required this.onDismiss,
  });
}
