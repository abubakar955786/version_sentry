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

  @override
  void initState() {
    super.initState();
    _load();

    /// The built-in screens only open the store. For an in-app download on
    /// Android, listen here and handle the progress however you need — no UI
    /// required. Subscribe before calling start(), or you'll miss early ticks.
    _progressSubscription = VersionSentryAutoUpdate.progress.listen((progress) {
      debugPrint(progress.status.name); // pending, downloading, downloaded, installing, installed…
      debugPrint('${progress.percent}'); // 0–100, or null while indeterminate
      debugPrint(progress.label); // 'Downloading… 42%'

      if (progress.status.isReadyToInstall) {
        VersionSentryAutoUpdate.completeInstall(); // installs and restarts the app
      }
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
    return VersionSentryWidget(
      showMajorUpdate: true,
      showMinorUpdate: true,
      showPatchUpdate: false,

      updateReminder: const Duration(hours: 12), // Patch & minor update reminder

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
      /// `request` carries both versions, the release note for this type, and
      /// onUpdate (opens the store) / onDismiss, so your screen behaves like
      /// the built-in ones.
      ///
      /// Major: your own blocking route. Nothing dismisses it for you —
      /// request.onDismiss is a no-op for this type.
      // onMajorUpdate: (context, request) => Navigator.of(context).push(
      //   MaterialPageRoute<void>(
      //     builder: (_) => MyForcedUpdateScreen(request: request),
      //   ),
      // ),
      ///
      /// Minor: your own sheet. Still throttled by updateReminder, so it
      /// fires at most once per interval — pass Duration.zero to be called on
      /// every launch and pace it yourself.
      // onMinorUpdate: (context, request) => showModalBottomSheet<void>(
      //   context: context,
      //   builder: (_) => MyUpdateSheet(request: request),
      // ),
      ///
      /// Patch: anything you like, down to a snackbar. Throttled like minor.
      // onPatchUpdate: (context, request) =>
      //     ScaffoldMessenger.of(context).showSnackBar(
      //   SnackBar(
      //     content: Text('Version ${request.info.storeVersion} is available'),
      //     action: SnackBarAction(
      //       label: 'Update',
      //       onPressed: request.onUpdate,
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
                onPressed: _startInAppUpdate,
                child: const Text('Download in-app (Android)'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
