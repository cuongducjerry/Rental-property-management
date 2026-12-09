// File nay duoc sinh tu dong cho du an Firebase smart-tro-prm393.
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for use with your Firebase apps.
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
      case TargetPlatform.windows:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for windows.',
        );
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDSGIyr7e4oyZ6BRA0np7FpUTOVVeT6CVc',
    appId: '1:215986782451:web:demo',
    messagingSenderId: '215986782451',
    projectId: 'smart-tro-prm393',
    authDomain: 'smart-tro-prm393.firebaseapp.com',
    storageBucket: 'smart-tro-prm393.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDSGIyr7e4oyZ6BRA0np7FpUTOVVeT6CVc',
    appId: '1:215986782451:android:d752c0bc2316bb3a5a3786',
    messagingSenderId: '215986782451',
    projectId: 'smart-tro-prm393',
    storageBucket: 'smart-tro-prm393.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyDSGIyr7e4oyZ6BRA0np7FpUTOVVeT6CVc',
    appId: '1:215986782451:ios:demo',
    messagingSenderId: '215986782451',
    projectId: 'smart-tro-prm393',
    storageBucket: 'smart-tro-prm393.firebasestorage.app',
    iosBundleId: 'com.prm393.smartTro',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyDSGIyr7e4oyZ6BRA0np7FpUTOVVeT6CVc',
    appId: '1:215986782451:ios:demo',
    messagingSenderId: '215986782451',
    projectId: 'smart-tro-prm393',
    storageBucket: 'smart-tro-prm393.firebasestorage.app',
    iosBundleId: 'com.prm393.smartTro',
  );
}
