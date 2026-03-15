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
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyCPyig3bt49T1nGVkf8TDGIiq2PlmrazNE',
    appId: '1:898024306951:web:d66b34a00534261870ada2',
    messagingSenderId: '898024306951',
    projectId: 'worker-dfa6c',
    authDomain: 'worker-dfa6c.firebaseapp.com',
    storageBucket: 'worker-dfa6c.firebasestorage.app',
    measurementId: 'G-T7E5ZJ0T87',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCKWHzdnLI186hZP4QoZ1fOGeTX0Y4rpIw',
    appId: '1:898024306951:android:b6c98f7becaff48070ada2',
    messagingSenderId: '898024306951',
    projectId: 'worker-dfa6c',
    storageBucket: 'worker-dfa6c.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyCKWHzdnLI186hZP4QoZ1fOGeTX0Y4rpIw',
    appId: '1:898024306951:ios:PLACEHOLDER_IOS_APP_ID',
    messagingSenderId: '898024306951',
    projectId: 'worker-dfa6c',
    storageBucket: 'worker-dfa6c.firebasestorage.app',
    iosBundleId: 'com.workermanagement.workerManagement',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyCKWHzdnLI186hZP4QoZ1fOGeTX0Y4rpIw',
    appId: '1:898024306951:macos:PLACEHOLDER_MACOS_APP_ID',
    messagingSenderId: '898024306951',
    projectId: 'worker-dfa6c',
    storageBucket: 'worker-dfa6c.firebasestorage.app',
    iosBundleId: 'com.workermanagement.workerManagement',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyCKWHzdnLI186hZP4QoZ1fOGeTX0Y4rpIw',
    appId: '1:898024306951:windows:PLACEHOLDER_WINDOWS_APP_ID',
    messagingSenderId: '898024306951',
    projectId: 'worker-dfa6c',
    storageBucket: 'worker-dfa6c.firebasestorage.app',
  );
}
