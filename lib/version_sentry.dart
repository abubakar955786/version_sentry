library version_sentry;

import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:version/version.dart';
import 'package:version_sentry/network_manager/network_manager.dart';
import 'package:version_sentry/version_sentry_info.dart';

class VersionSentry {
  /// Called by Flutter's plugin registrant on iOS, where the plugin is Dart-only. Does nothing:
  /// iOS has no in-app update API, so there is no native code to register.
  static void registerWith() {}

  static Future<VersionSentryInfo?> versionSentryInfo({
    String? packageName, String? bundleId,
    bool androidHtmlReleaseNotes = false,
  }) async {
    // Validate platform
    if (!Platform.isAndroid && !Platform.isIOS) {
      throw Exception('Unsupported platform - Only Android/iOS supported');
    }

    final packageInfo = await PackageInfo.fromPlatform();

    final platform = Platform.isAndroid ? 'Android' : 'iOS';
    final package = packageName ?? packageInfo.packageName;
    final bundle = bundleId ?? packageInfo.packageName;


    // Initialize default values
    String storeVersion = '0.0.0';
    String releaseNotes = '';
    String storeUrl = '';
    bool needsUpdate = false;
    bool isMajorUpdate = false;
    bool isMinorUpdate = false;
    bool isPatchUpdate = false;


    try {

      final Map<String, dynamic>? storeResult = await NetworkManager.getAppInfo(
          packageName: package,
          bundleId: bundle,
          androidHtmlReleaseNotes: androidHtmlReleaseNotes,
      );

      storeVersion = storeResult?['storeVersion'] ?? '0.0.0';
      releaseNotes = storeResult?['releaseNotes'] ?? '';
      storeUrl = storeResult?['storeUrl'] ?? '';


      // Version comparison
      final current = Version.parse(packageInfo.version);
      final store = Version.parse(storeVersion);

      if (store > current) {
        needsUpdate = true;
        isMajorUpdate = store.major > current.major;
        isMinorUpdate = store.minor > current.minor;
        isPatchUpdate = store.patch > current.patch;
      }

      return VersionSentryInfo(
        platform: platform,
        currentVersion: packageInfo.version,
        storeVersion: storeVersion,
        needsUpdate: needsUpdate,
        isMajorUpdate: isMajorUpdate,
        isMinorUpdate: isMinorUpdate,
        isPatchUpdate: isPatchUpdate,
        releaseNotes: releaseNotes,
        packageName: package,
        storeUrl: storeUrl,
        bundleId: bundle
      );

    } catch (e) {
      debugPrint('VersionSentry Error: ${e.toString()}');
      return VersionSentryInfo(
          platform: platform,
          currentVersion: packageInfo.version,
          storeVersion: storeVersion,
          needsUpdate: needsUpdate,
          isMajorUpdate: isMajorUpdate,
          isMinorUpdate: isMinorUpdate,
          isPatchUpdate: isPatchUpdate,
          releaseNotes: releaseNotes,
          packageName: package,
          storeUrl: storeUrl,
          bundleId: bundle,
      );
     // throw Exception('VersionSentry Error: ${e.toString()}');
    }
  }
}