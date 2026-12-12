import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/glass.dart';
import 'features/chat/chat_pages.dart';
import 'core/theme.dart';

/// Diisi dari main.dart saat sudah masuk.
final accountSectionProvider = Provider<Widget>((ref) => const SizedBox.shrink());

/// Diisi dari main.dart saat sudah masuk.
final chatTabProvider = Provider<Widget>(
  (ref) => const EmptyPage(icon: Icons.chat_bubble_outline, text: 'Belum ada chat'),
);

const _tabs = [
  (path: '/', label: 'Chat', icon: Icons.chat_bubble_outline, empty: 'Belum ada chat'),
  (path: '/status', label: 'Status', icon: Icons.donut_large, empty: 'Belum ada status'),
  (path: '/panggilan', label: 'Panggilan', icon: Icons.call_outlined, empty: 'Belum ada panggilan'),
  (path: '/pengaturan', label: 'Pengaturan', icon: Icons.settings_outlined, empty: ''),
];

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    routes: [
      GoRoute(
        path: '/tambah',
        builder: (context, state) => const AddContactPage(),
      ),
      GoRoute(
        path: '/chat/:id',
        builder: (context, state) =>
            ChatRoomPage(peerId: state.pathParameters['id']!),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => Shell(shell: shell),
        branches: [
          for (final tab in _tabs)
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: tab.path,
                  builder: (context, state) => switch (tab.path) {
                    '/pengaturan' => const SettingsPage(),
                    '/' => Consumer(
                        builder: (context, ref, _) => ref.watch(chatTabProvider),
                      ),
                    _ => EmptyPage(icon: tab.icon, text: tab.empty),
                  },
                ),
              ],
            ),
        ],
      ),
    ],
  );
});

class ZappApp extends ConsumerWidget {
  const ZappApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'Zapp',
      debugShowCheckedModeBanner: false,
      theme: zappTheme(Brightness.light),
      darkTheme: zappTheme(Brightness.dark),
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) => Aurora(child: child!),
    );
  }
}

class Shell extends StatelessWidget {
  const Shell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      appBar: AppBar(
        title: Text(
          shell.currentIndex == 0 ? 'Zapp' : _tabs[shell.currentIndex].label,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          if (shell.currentIndex == 0)
            IconButton(
              onPressed: () => context.push('/tambah'),
              icon: const Icon(Icons.person_add_alt_1),
              tooltip: 'Tambah kontak',
            ),
        ],
      ),
      body: shell,
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(12),
        child: Glass(
          child: NavigationBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            selectedIndex: shell.currentIndex,
            onDestinationSelected: shell.goBranch,
            destinations: [
              for (final tab in _tabs)
                NavigationDestination(icon: Icon(tab.icon), label: tab.label),
            ],
          ),
        ),
      ),
    );
  }
}

class EmptyPage extends StatelessWidget {
  const EmptyPage({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Glass(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [Icon(icon, size: 48), const SizedBox(height: 12), Text(text)],
          ),
        ),
      ),
    );
  }
}

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ref.watch(accountSectionProvider),
        const SizedBox(height: 12),
        Glass(
          child: SwitchListTile(
            title: const Text('Mode ringan'),
            subtitle: const Text('Matikan efek blur'),
            value: ref.watch(liteModeProvider),
            onChanged: (v) => ref.read(liteModeProvider.notifier).state = v,
          ),
        ),
      ],
    );
  }
}
