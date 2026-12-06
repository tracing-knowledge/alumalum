// Firebase 연결 정보(프로젝트 alumalum-ini). android 는 google-services.json, web 은 `firebase apps:sdkconfig WEB` 값과 같다.
// 다른 Firebase 프로젝트로 옮길 때는 수정 가이드의 'Firebase 바꾸기'를 따른다.
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

abstract final class DefaultFirebaseOptions {
  /// 웹 빌드(flutter build web)는 web, 그 밖에는 android 설정을 쓴다.
  static FirebaseOptions get currentPlatform => kIsWeb ? web : android;

  static const android = FirebaseOptions(
    apiKey: 'AIzaSyCoeoIkymg6vX62e1aM0K4s5RhTpVTtzsw',
    appId: '1:282794332467:android:ee8519e16a15330fca6e46',
    messagingSenderId: '282794332467',
    projectId: 'alumalum-ini',
    storageBucket: 'alumalum-ini.firebasestorage.app',
  );

  static const web = FirebaseOptions(
    apiKey: 'AIzaSyDTnqzq0YstyaDgtyYnJKZDpM9NMPBgGoQ',
    appId: '1:282794332467:web:c4aa5a9a318dd462ca6e46',
    messagingSenderId: '282794332467',
    projectId: 'alumalum-ini',
    authDomain: 'alumalum-ini.firebaseapp.com',
    storageBucket: 'alumalum-ini.firebasestorage.app',
  );
}
