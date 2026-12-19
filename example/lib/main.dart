import 'dart:async';
import 'package:flutter/material.dart';
import 'package:version_sentry/auto_update/version_sentry_auto_update.dart';
import 'package:version_sentry/auto_update/version_sentry_update_progress.dart';
import 'package:version_sentry/version_sentry.dart';
import 'package:version_sentry/version_sentry_info.dart';
import 'package:version_sentry/version_sentry_widget/version_sentry_widget.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Version Sentry',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const MyHomePage(),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  VersionSentryInfo? info;
  StreamSubscription<VersionSentryUpdateProgress>? _progressSubscription;
  VersionSentryUpdateProgress? _progress;

  @override
  void initState() {
    super.initState();
    _load();

    /// With androidBackgroundUpdate: true the widget downloads and installs in the
    /// background on its own. Listening here is optional — it only shows the
    /// details below. Subscribe before start(), or you'll miss early ticks.
    _progressSubscription = VersionSentryAutoUpdate.progress.listen((progress) {
      debugPrint(progress.status.name); // pending, downloading, downloaded, installing, installed…
      debugPrint('${progress.percent}'); // 0–100, or null while indeterminate
      debugPrint(progress.label); // 'Downloading… 42%'

      if (mounted) setState(() => _progress = progress);

      /// Driving it yourself with androidBackgroundUpdate: false? Install here:
      // if (progress.status.isReadyToInstall) {
      //   VersionSentryAutoUpdate.completeInstall(); // installs and restarts the app
      // }
    });
  }

  @override
  void dispose() {
    _progressSubscription?.cancel();
    super.dispose();
  }

  /// Starts Play's in-app download; progress arrives in the listener above.
  Future<void> _startInAppUpdate() async {
    if (info?.needsUpdate ?? false) {
      await VersionSentryAutoUpdate.start();
    }
  }

  /// A download or install is running, so the button shouldn't start another.
  bool get _isUpdating {
    final status = _progress?.status;
    return status == VersionSentryUpdateStatus.pending ||
        status == VersionSentryUpdateStatus.downloading ||
        status == VersionSentryUpdateStatus.installing;
  }

  /// Status, percentage and byte counts from the latest progress tick.
  List<Widget> _progressDetails() {
    final progress = _progress;
    if (progress == null) return const [Text('Status: idle')];

    return [
      Text('Status: ${progress.status.name}'), // pending, downloading, downloaded, installing…
      Text(progress.label), // 'Downloading… 42%', 'Installing…'
      Text('Progress: ${progress.percent?.toString() ?? '—'}%'),
      Text('Bytes: ${progress.bytesDownloaded} / ${progress.totalBytesToDownload}'),
      if (progress.status == VersionSentryUpdateStatus.downloading ||
          progress.status == VersionSentryUpdateStatus.pending) ...[
        const SizedBox(height: 8),
        /// fraction is null while the size is unknown -> indeterminate bar.
        LinearProgressIndicator(value: progress.fraction),
      ],
    ];
  }

  Future<void> _load() async {
    /// Everything the package knows, without showing any UI.
    final result = await VersionSentry.versionSentryInfo();
    if (!mounted) return;
    setState(() => info = result);
  }

  @override
  Widget build(BuildContext context) {
    /// Wraps the app and prompts on its own: major -> blocking full-screen,
    /// minor and patch -> the same bottom sheet (patch is off by default).
    /// Only one popup shows per launch: major first, then Play's background
    /// update dialog (Android), then minor / patch.
    return VersionSentryWidget(
      /// Android only: Play's "Update available" dialog, then a background
      /// download. While Play offers an update, minor and patch prompts stay
      /// hidden; a shown major update still wins. Ignored on iOS.
      androidBackgroundUpdate: true,

      showMajorUpdate: true,
      showMinorUpdate: true,
      showPatchUpdate: false,

      /// How long to wait before showing each prompt again. Major has none:
      /// it shows on every launch.
      minorUpdateReminder: const Duration(hours: 12),
      patchUpdateReminder: const Duration(hours: 12),
      androidBackgroundUpdateReminder: const Duration(hours: 12),

      /// One release note per update type, each with a built-in default. Pass
      /// them only to match your own tone. They replace the store's own notes,
      /// which stay available on VersionSentryInfo.releaseNotes.
      // majorReleaseNote: 'This update is required to keep using the app.',
      // minorReleaseNote: 'A new version is available.',
      // patchReleaseNote: 'A few fixes are ready. This one is quick.',

      /// Handlers show your own UI instead of a built-in screen.
      ///
      /// A handler takes over outright: the built-in screen is never shown, and
      /// the show* flag above stops applying to that type — the flags only gate
      /// the built-in screens. So onPatchUpdate below still fires even with
      /// showPatchUpdate: false.
      ///
      /// Each handler is handed the VersionSentryInfo: both versions, the
      /// update flags and storeUrl. Open storeUrl (e.g. with url_launcher) to
      /// send the user to the Play Store or App Store.
      ///
      /// Major: your own blocking route. Wins over androidBackgroundUpdate.
      // onMajorUpdate: (context, info) => Navigator.of(context).push(
      //   MaterialPageRoute<void>(
      //     builder: (_) => MyForcedUpdateScreen(info: info),
      //   ),
      // ),
      ///
      /// Minor: your own sheet. Still throttled by minorUpdateReminder, so it
      /// fires at most once per interval — pass Duration.zero to be called on
      /// every launch and pace it yourself.
      // onMinorUpdate: (context, info) => showModalBottomSheet<void>(
      //   context: context,
      //   builder: (_) => MyUpdateSheet(info: info),
      // ),
      ///
      /// Patch: anything you like, down to a snackbar. Throttled by
      /// patchUpdateReminder.
      // onPatchUpdate: (context, info) =>
      //     ScaffoldMessenger.of(context).showSnackBar(
      //   SnackBar(
      //     content: Text('Version ${info.storeVersion} is available'),
      //     action: SnackBarAction(
      //       label: 'Update',
      //       onPressed: () => launchUrl(Uri.parse(info.storeUrl)),
      //     ),
      //   ),
      // ),


      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Theme.of(context).colorScheme.inversePrimary,
          title: const Text('Version Sentry'),
        ),
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Installed: ${info?.currentVersion ?? '…'}'),
              Text('Store: ${info?.storeVersion ?? '…'}'),
              Text('Needs update: ${info?.needsUpdate ?? false}'),
              Text('Major: ${info?.isMajorUpdate ?? false}'),
              Text('Minor: ${info?.isMinorUpdate ?? false}'),
              Text('Patch: ${info?.isPatchUpdate ?? false}'),
              Text('Store URL: ${info?.storeUrl ?? '…'}'),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _isUpdating ? null : _startInAppUpdate,
                child: const Text('Download in-app (Android)'),
              ),
              const SizedBox(height: 16),
              ..._progressDetails(),
            ],
          ),
        ),
      ),
    );
  }
}
