import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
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

  static const FirebaseOptions web = FirebaseOptions(
    // Конфігурація Web-застосунку "Apartment Planner Web" з Firebase Console
    apiKey: 'AIzaSyApg-1TBrRuw2JaROTUysPMQ9M39PfXTIE',
    appId: '1:735440769846:web:a58027c06c986e4c181997',
    messagingSenderId: '735440769846',
    projectId: 'apartment-repair-planner',
    authDomain: 'apartment-repair-planner.firebaseapp.com',
    storageBucket: 'apartment-repair-planner.firebasestorage.app',
    measurementId: 'G-764EQVG6W4',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAVfS_XNEvEbyR-sgHjlqqCigsKTB1tVBk',
    appId: '1:735440769846:android:b8f63f3e907be7c6181997',
    messagingSenderId: '735440769846',
    projectId: 'apartment-repair-planner',
    storageBucket: 'apartment-repair-planner.firebasestorage.app',
  );
}