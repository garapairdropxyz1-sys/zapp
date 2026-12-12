import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'features/auth/login_page.dart';
import 'features/chat/chat_pages.dart';
import 'features/profile/account_section.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: const String.fromEnvironment('SUPABASE_URL'),
    anonKey: const String.fromEnvironment('SUPABASE_KEY'),
  );
  runApp(const Root());
}

class Root extends StatelessWidget {
  const Root({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Supabase.instance.client.auth;
    return StreamBuilder<AuthState>(
      stream: auth.onAuthStateChange,
      builder: (context, snapshot) {
        final user = auth.currentSession?.user;
        return ProviderScope(
          key: ValueKey(user?.id),
          overrides: [
            if (user != null) ...[
              accountSectionProvider.overrideWithValue(const AccountSection()),
              chatTabProvider.overrideWithValue(const ChatListPage()),
            ],
          ],
          child: user == null ? const LoginApp() : const ZappApp(),
        );
      },
    );
  }
}
