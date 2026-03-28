import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        return web;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyCvn9EqYVbIBd2lAljRWvF3HqBHLOrml-s',
    appId: '1:307939661478:web:4af8bb6825debfd170c667',
    messagingSenderId: '307939661478',
    projectId: 'health-app-65994',
    authDomain: 'health-app-65994.firebaseapp.com',
    storageBucket: 'health-app-65994.firebasestorage.app',
    measurementId: 'G-LZRT6N8XZX',
  );

  // Use the same config for Android/iOS for now (web-only app)
  static const FirebaseOptions android = web;
  static const FirebaseOptions ios = web;
}
