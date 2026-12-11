import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/glass.dart';

class AccountSection extends StatefulWidget {
  const AccountSection({super.key});

  @override
  State<AccountSection> createState() => _AccountSectionState();
}

class _AccountSectionState extends State<AccountSection> {
  final db = Supabase.instance.client;
  final name = TextEditingController();
  final about = TextEditingController();
  String? username;
  String? message;

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    name.dispose();
    about.dispose();
    super.dispose();
  }

  Future<void> load() async {
    try {
      final row = await db
          .from('profiles')
          .select()
          .eq('id', db.auth.currentUser!.id)
          .single();
      if (!mounted) return;
      setState(() {
        username = row['username'] as String;
        name.text = row['display_name'] as String? ?? '';
        about.text = row['about'] as String? ?? '';
        message = null;
      });
    } catch (_) {
      if (mounted) setState(() => message = 'Gagal memuat profil.');
    }
  }

  Future<void> save() async {
    String result;
    try {
      await db.from('profiles').update({
        'display_name': name.text.trim(),
        'about': about.text.trim(),
      }).eq('id', db.auth.currentUser!.id);
      result = 'Tersimpan';
    } catch (_) {
      result = 'Gagal menyimpan.';
    }
    if (mounted) setState(() => message = result);
  }

  @override
  Widget build(BuildContext context) {
    return Glass(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text(username == null ? 'Memuat profil…' : '@$username'),
            TextField(
              controller: name,
              maxLength: 50,
              decoration: const InputDecoration(labelText: 'Nama'),
            ),
            TextField(
              controller: about,
              maxLength: 140,
              decoration: const InputDecoration(labelText: 'Info'),
            ),
            if (message != null) Text(message!),
            FilledButton(
              onPressed: username == null ? load : save,
              child: Text(username == null ? 'Coba lagi' : 'Simpan'),
            ),
            TextButton(
              onPressed: () => db.auth.signOut(),
              child: const Text('Keluar'),
            ),
          ],
        ),
      ),
    );
  }
}
