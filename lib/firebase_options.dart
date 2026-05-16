// File dynamically generated
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError(
        'DefaultFirebaseOptions have not been configured for web.',
      );
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyD-2JIMadICvO1ZAhQnHSoq-zcEpVbFkBA',
    appId: '1:239878904113:android:fa1f203087090126e57810',
    messagingSenderId: '239878904113',
    projectId: 'expense-tracker-f1515',
    storageBucket: 'expense-tracker-f1515.firebasestorage.app',
  );
}
