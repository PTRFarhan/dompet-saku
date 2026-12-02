import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../firebase_options.dart';
import '../tentang.dart';
import '../theme.dart';
import '../widgets/common.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _daftar = false;
  bool _loading = false;
  bool _gLoading = false;
  bool _lihat = false;
  String? _err;
  final _nama = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();

  String _pesan(Object e) {
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'invalid-email':
          return 'Format email tidak valid.';
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          return 'Email atau password salah.';
        case 'email-already-in-use':
          return 'Email ini sudah terdaftar. Silakan masuk.';
        case 'weak-password':
          return 'Password minimal 6 karakter.';
        case 'too-many-requests':
          return 'Terlalu banyak percobaan. Coba lagi beberapa menit lagi.';
        case 'network-request-failed':
          return 'Tidak ada koneksi internet.';
        case 'popup-closed-by-user':
        case 'cancelled-popup-request':
          return 'Login Google dibatalkan.';
        case 'unauthorized-domain':
          return 'Domain website belum diizinkan di Firebase (Authorized domains).';
        case 'account-exists-with-different-credential':
          return 'Email ini sudah terdaftar dengan cara login lain.';
      }
      return e.message ?? e.code;
    }
    return e.toString();
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    final pass = _pass.text;
    if (email.isEmpty || pass.isEmpty || (_daftar && _nama.text.trim().isEmpty)) {
      setState(() => _err = 'Lengkapi semua isian dulu.');
      return;
    }
    setState(() {
      _loading = true;
      _err = null;
    });
    try {
      final auth = FirebaseAuth.instance;
      if (_daftar) {
        final cred = await auth.createUserWithEmailAndPassword(
            email: email, password: pass);
        await cred.user?.updateDisplayName(_nama.text.trim());
      } else {
        await auth.signInWithEmailAndPassword(email: email, password: pass);
      }
    } catch (e) {
      if (mounted) setState(() => _err = _pesan(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _google() async {
    setState(() {
      _gLoading = true;
      _err = null;
    });
    try {
      if (kIsWeb) {
        await FirebaseAuth.instance.signInWithPopup(GoogleAuthProvider());
      } else {
        final g = GoogleSignIn(serverClientId: googleServerClientId);
        await g.signOut();
        final acc = await g.signIn();
        if (acc == null) return;
        final a = await acc.authentication;
        final cred = GoogleAuthProvider.credential(
            idToken: a.idToken, accessToken: a.accessToken);
        await FirebaseAuth.instance.signInWithCredential(cred);
      }
    } catch (e) {
      if (mounted) setState(() => _err = _pesan(e));
    } finally {
      if (mounted) setState(() => _gLoading = false);
    }
  }

  Future<void> _lupa() async {
    final email = _email.text.trim();
    if (email.isEmpty) {
      setState(() => _err = 'Isi email dulu, lalu ketuk "Lupa password" lagi.');
      return;
    }
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (mounted) toast(context, 'Link atur ulang password dikirim ke $email');
    } catch (e) {
      if (mounted) setState(() => _err = _pesan(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _Logo(),
                  const SizedBox(height: 28),
                  Text(_daftar ? 'Buat akun' : 'Masuk',
                      style: tTitle.copyWith(fontSize: 30, letterSpacing: -0.8)),
                  const SizedBox(height: 6),
                  Text(
                    _daftar
                        ? 'Satu akun untuk aplikasi Android dan website.'
                        : 'Lanjutkan catatan keuanganmu.',
                    style: tBody.copyWith(color: C.muted, fontSize: 15),
                  ),
                  const SizedBox(height: 24),
                  if (_daftar) ...[
                    Field(controller: _nama, label: 'Nama panggilan', hint: 'Misal: Farhan'),
                    const SizedBox(height: 14),
                  ],
                  Field(
                    controller: _email,
                    label: 'Email',
                    hint: 'nama@email.com',
                    keyboard: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 14),
                  Field(
                    controller: _pass,
                    label: 'Password',
                    hint: _daftar ? 'Minimal 6 karakter' : '',
                    obscure: !_lihat,
                    onSubmitted: (_) => _submit(),
                    suffix: IconButton(
                      icon: Icon(_lihat ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                          color: C.muted, size: 20),
                      onPressed: () => setState(() => _lihat = !_lihat),
                    ),
                  ),
                  if (!_daftar)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _lupa,
                        child: const Text('Lupa password?',
                            style: TextStyle(color: C.inkSoft, fontFamily: kFont)),
                      ),
                    )
                  else
                    const SizedBox(height: 16),
                  if (_err != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: C.out.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(_err!, style: tBody.copyWith(color: C.out, fontSize: 13.5)),
                    ),
                    const SizedBox(height: 14),
                  ],
                  InkButton(
                    text: _daftar ? 'Buat akun' : 'Masuk',
                    loading: _loading,
                    onPressed: _submit,
                  ),
                  const SizedBox(height: 18),
                  Row(children: [
                    const Expanded(child: Divider(color: C.line)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text('atau', style: tBody.copyWith(color: C.muted, fontSize: 13)),
                    ),
                    const Expanded(child: Divider(color: C.line)),
                  ]),
                  const SizedBox(height: 18),
                  LineButton(
                    text: _gLoading ? 'Menghubungkan...' : 'Lanjut dengan Google',
                    onPressed: _gLoading ? null : _google,
                    leading: const _GMark(),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(_daftar ? 'Sudah punya akun?' : 'Belum punya akun?',
                          style: tBody.copyWith(color: C.muted)),
                      TextButton(
                        onPressed: () => setState(() {
                          _daftar = !_daftar;
                          _err = null;
                        }),
                        child: Text(_daftar ? 'Masuk' : 'Daftar',
                            style: const TextStyle(
                                fontFamily: kFont,
                                color: C.ink,
                                fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text('$kKelompok · $kMataKuliah',
                      textAlign: TextAlign.center,
                      style: tBody.copyWith(color: C.muted, fontSize: 12)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: C.ink,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Stack(children: [
          Positioned(
            right: 7,
            top: 15,
            child: Container(
              width: 12,
              height: 12,
              decoration: const BoxDecoration(color: C.warn, shape: BoxShape.circle),
            ),
          ),
          Positioned(
            left: 8,
            top: 10,
            child: Container(width: 16, height: 3, color: Colors.white),
          ),
          Positioned(
            left: 8,
            top: 18,
            child: Container(width: 11, height: 3, color: Colors.white70),
          ),
          Positioned(
            left: 8,
            top: 26,
            child: Container(width: 14, height: 3, color: Colors.white54),
          ),
        ]),
      ),
      const SizedBox(width: 12),
      const Text('Dompet Saku',
          style: TextStyle(
              fontFamily: kFont,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: C.ink)),
    ]);
  }
}

/// Huruf G sederhana sebagai penanda tombol Google.
class _GMark extends StatelessWidget {
  const _GMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: C.line),
        color: Colors.white,
      ),
      child: const Text('G',
          style: TextStyle(
              fontFamily: kFont,
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: Color(0xFF4285F4))),
    );
  }
}
