import 'package:firebase_core/firebase_core.dart';

/// Konfigurasi Firebase untuk website.
/// apiKey diisi saat build dari GitHub Secret FIREBASE_WEB_API_KEY,
/// supaya kunci tidak ikut tersimpan di repo.
const FirebaseOptions webOptions = FirebaseOptions(
  apiKey: String.fromEnvironment('FIREBASE_WEB_API_KEY'),
  appId: '1:263058086032:web:2f70f4f9fbd84dc0b92015',
  messagingSenderId: '263058086032',
  projectId: 'dompet-saku-45f36',
  authDomain: 'dompet-saku-45f36.firebaseapp.com',
  storageBucket: 'dompet-saku-45f36.firebasestorage.app',
);

/// Client ID OAuth tipe web, dipakai Google Sign-In di Android untuk meminta idToken.
const String googleServerClientId =
    '263058086032-mut69v7fbriovo918opgn26lp9d3sm8q.apps.googleusercontent.com';
