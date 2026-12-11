import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/glass.dart';
import '../../core/theme.dart';

class LoginApp extends StatelessWidget {
  const LoginApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Zapp',
        debugShowCheckedModeBanner: false,
        theme: zappTheme(Brightness.light),
        darkTheme: zappTheme(Brightness.dark),
        builder: (context, child) => Aurora(child: child!),
        home: const LoginPage(),
      );
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final email = TextEditingController();
  final password = TextEditingController();
  final username = TextEditingController();
  bool signUp = false;
  bool busy = false;
  String? error;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    username.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    final name = username.text.trim().toLowerCase();
    if (signUp && !RegExp(r'^[a-z0-9_]{3,20}$').hasMatch(name)) {
      setState(() => error = 'Username: 3-20 huruf, angka, atau _');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    final auth = Supabase.instance.client.auth;
    try {
      if (signUp) {
        await auth.signUp(
          email: email.text.trim(),
          password: password.text,
          data: {'username': name},
        );
      } else {
        await auth.signInWithPassword(
          email: email.text.trim(),
          password: password.text,
        );
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) setState(() => error = 'Tidak bisa terhubung. Cek internet.');
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Glass(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Text('Zapp', style: Theme.of(context).textTheme.displaySmall),
                  if (signUp)
                    TextField(
                      controller: username,
                      decoration: const InputDecoration(labelText: 'Username'),
                    ),
                  TextField(
                    controller: email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Email'),
                  ),
                  TextField(
                    controller: password,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Password'),
                  ),
                  const SizedBox(height: 16),
                  if (error != null) Text(error!),
                  FilledButton(
                    onPressed: busy ? null : submit,
                    child: Text(signUp ? 'Daftar' : 'Masuk'),
                  ),
                  TextButton(
                    onPressed: () => setState(() => signUp = !signUp),
                    child: Text(signUp ? 'Sudah punya akun' : 'Buat akun baru'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
