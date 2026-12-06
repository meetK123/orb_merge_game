import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:in_app_update/in_app_update.dart';

/// Checks Google Play for app updates on Android release builds.
class UpdateService {
  UpdateService._();

  static bool _checkedThisSession = false;

  static Future<void> checkForUpdates() async {
    if (_checkedThisSession || kIsWeb || kDebugMode || !Platform.isAndroid) {
      return;
    }
    _checkedThisSession = true;

    try {
      final info = await InAppUpdate.checkForUpdate();
      if (info.updateAvailability != UpdateAvailability.updateAvailable) {
        return;
      }

      if (info.flexibleUpdateAllowed) {
        final result = await InAppUpdate.startFlexibleUpdate();
        if (result == AppUpdateResult.success) {
          await InAppUpdate.completeFlexibleUpdate();
        }
      } else if (info.immediateUpdateAllowed) {
        await InAppUpdate.performImmediateUpdate();
      }
    } catch (e) {
      debugPrint('In-app update check skipped: $e');
    }
  }
}
