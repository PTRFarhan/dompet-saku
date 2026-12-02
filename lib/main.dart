import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'firebase_options.dart';
import 'native.dart';
import 'repo.dart';
import 'screens/auth_screen.dart';
import 'screens/home_shell.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) {
    await Firebase.initializeApp(options: webOptions);
  } else {
    // Android membaca konfigurasi dari google-services.json.
    await Firebase.initializeApp();
  }
  runApp(const DompetApp());
}

class DompetApp extends StatelessWidget {
  const DompetApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Dompet Saku',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      locale: const Locale('id'),
      supportedLocales: const [Locale('id'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
                child: CircularProgressIndicator(color: C.ink, strokeWidth: 2)),
          );
        }
        final user = snap.data;
        if (user == null) return const AuthScreen();
        return _Siapkan(user: user);
      },
    );
  }
}

/// Memastikan dokumen pengguna ada sebelum masuk ke beranda.
class _Siapkan extends StatefulWidget {
  final User user;
  const _Siapkan({required this.user});

  @override
  State<_Siapkan> createState() => _SiapkanState();
}

class _SiapkanState extends State<_Siapkan> {
  late final Future<void> _f;

  @override
  void initState() {
    super.initState();
    _f = () async {
      try {
        await Repo.ensureUser(widget.user);
      } catch (e) {
        debugPrint('ensureUser: $e');
      }
      Native.onLogin();
    }();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _f,
      builder: (context, s) {
        if (s.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(
                child: CircularProgressIndicator(color: C.ink, strokeWidth: 2)),
          );
        }
        return HomeShell(key: ValueKey(widget.user.uid));
      },
    );
  }
}
