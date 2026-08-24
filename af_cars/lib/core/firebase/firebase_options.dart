import 'package:firebase_core/firebase_core.dart';

/// Firebase project configuration.
///
/// The app keeps working fully offline when these values are left as
/// placeholders. To enable cloud sync (shared admin PIN + phone, vehicles,
/// leads and test drives), create a Firebase project and paste the Android
/// app values here:
///   1. Firebase console -> Project settings -> Your apps -> Android
///   2. Copy `google-services.json` values (or use the Firebase CLI to
///      generate this file automatically with `flutterfire configure`).
///
/// `flutterfire configure` replaces this file with real values for you.
class AppFirebaseOptions {
  AppFirebaseOptions._();

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'YOUR_ANDROID_API_KEY',
    appId: 'YOUR_ANDROID_APP_ID',
    messagingSenderId: 'YOUR_SENDER_ID',
    projectId: 'YOUR_PROJECT_ID',
    storageBucket: 'YOUR_PROJECT_ID.appspot.com',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'YOUR_IOS_API_KEY',
    appId: 'YOUR_IOS_APP_ID',
    messagingSenderId: 'YOUR_SENDER_ID',
    projectId: 'YOUR_PROJECT_ID',
    storageBucket: 'YOUR_PROJECT_ID.appspot.com',
    iosBundleId: 'com.afcars.af_cars',
  );

  static bool get isConfigured => _real(android.apiKey) && _real(android.appId);

  static bool _real(String value) =>
      value.isNotEmpty && !value.startsWith('YOUR_');
}
