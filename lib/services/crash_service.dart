import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Sends crashes to Firebase Crashlytics. No name, email or account id is
/// attached to a report.
class CrashService {
  /// Call once, after Firebase has started.
  static void start() {
    final crashlytics = FirebaseCrashlytics.instance;
    // Errors Flutter catches: build, layout and paint.
    FlutterError.onError = crashlytics.recordFlutterFatalError;
    // Errors nothing else caught, e.g. in an async function.
    PlatformDispatcher.instance.onError = (error, stack) {
      crashlytics.recordError(error, stack, fatal: true);
      return true;
    };
  }

  /// A harmless report, to see that the console receives them.
  static Future<void> sendTestReport() => FirebaseCrashlytics.instance
      .recordError(Exception('Test report'), StackTrace.current);
}
