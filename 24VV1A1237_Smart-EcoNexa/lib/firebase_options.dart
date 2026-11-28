import 'package:firebase_core/firebase_core.dart';

class DefaultFirebaseOptions {
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBno6bkrCNydPoGMnb0hQJ0S7-ukKNk5oI',
    appId: '1:960619153989:web:41c447a2de4e9dd4f2712c',
    messagingSenderId: '960619153989',
    projectId: 'smart-econexa',
    authDomain: 'smart-econexa.firebaseapp.com',
    storageBucket: 'smart-econexa.firebasestorage.app',
    measurementId: 'G-1HB4D8HFQY',
  );

  static FirebaseOptions get currentPlatform => web;
}
 