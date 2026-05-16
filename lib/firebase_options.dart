import 'package:firebase_core/firebase_core.dart';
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
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.linux:
        return linux;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.fuchsia:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyAAHUJ8iUTDYg3Vcb9Fpjv5HibgyYd6WS4',
    appId: '1:53564857095:web:749d1fdb6f41fb4ed203a2',
    messagingSenderId: '53564857095',
    projectId: 'clubhub-b0a8c',
    authDomain: 'clubhub-b0a8c.firebaseapp.com',
    storageBucket: 'clubhub-b0a8c.firebasestorage.app',
    measurementId: 'G-6CDDNECVZQ',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAIaaJuxjl-j_744MXWJn2aGRHu5bIP5ko',
    appId: '1:53564857095:android:33458fc0421d4246d203a2',
    messagingSenderId: '53564857095',
    projectId: 'clubhub-b0a8c',
    storageBucket: 'clubhub-b0a8c.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyB3Enn16seyLKANUxfatHJTLek_jxsRbec',
    appId: '1:53564857095:ios:7b8b297a16605645d203a2',
    messagingSenderId: '53564857095',
    projectId: 'clubhub-b0a8c',
    storageBucket: 'clubhub-b0a8c.firebasestorage.app',
    iosClientId:
        '53564857095-eth3a1j4ovb9mdijalbee9bt8ukn1ifq.apps.googleusercontent.com',
    iosBundleId: 'com.example.collegeClubhub',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyB3Enn16seyLKANUxfatHJTLek_jxsRbec',
    appId: '1:53564857095:ios:7b8b297a16605645d203a2',
    messagingSenderId: '53564857095',
    projectId: 'clubhub-b0a8c',
    storageBucket: 'clubhub-b0a8c.firebasestorage.app',
    iosClientId:
        '53564857095-eth3a1j4ovb9mdijalbee9bt8ukn1ifq.apps.googleusercontent.com',
    iosBundleId: 'com.example.collegeClubhub',
  );

  static const FirebaseOptions linux = FirebaseOptions(
    apiKey: 'REPLACE_WITH_LINUX_API_KEY',
    appId: 'REPLACE_WITH_LINUX_APP_ID',
    messagingSenderId: 'REPLACE_WITH_SENDER_ID',
    projectId: 'REPLACE_WITH_PROJECT_ID',
    storageBucket: 'REPLACE_WITH_PROJECT_ID.appspot.com',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyAAHUJ8iUTDYg3Vcb9Fpjv5HibgyYd6WS4',
    appId: '1:53564857095:web:74f623e64d1788afd203a2',
    messagingSenderId: '53564857095',
    projectId: 'clubhub-b0a8c',
    authDomain: 'clubhub-b0a8c.firebaseapp.com',
    storageBucket: 'clubhub-b0a8c.firebasestorage.app',
    measurementId: 'G-6X9SCBWX78',
  );
}
