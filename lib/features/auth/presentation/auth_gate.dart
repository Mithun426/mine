import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/firebase_providers.dart';
import '../../discover/presentation/discover_screen.dart';
import '../../matches/presentation/matches_screen.dart';
import '../../profile/application/profile_notifier.dart';
import '../../profile/presentation/profile_screen.dart';
import '../../profile/presentation/profile_setup_screen.dart';
import 'auth_screen.dart';

class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authStateChangesProvider);
    return auth.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (error, _) => Scaffold(body: Center(child: Text('$error'))),
      data: (user) {
        if (user == null) return const AuthScreen();
        return _AuthenticatedShell(uid: user.uid);
      },
    );
  }
}

class _AuthenticatedShell extends ConsumerStatefulWidget {
  const _AuthenticatedShell({required this.uid});

  final String uid;

  @override
  ConsumerState<_AuthenticatedShell> createState() =>
      _AuthenticatedShellState();
}

class _AuthenticatedShellState extends ConsumerState<_AuthenticatedShell> {
  int _index = 2;
  String? _discoverTitle;

  @override
  Widget build(BuildContext context) {
    final complete = ref.watch(profileCompleteProvider(widget.uid));
    return complete.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (error, _) =>
          Scaffold(body: Center(child: Text('Could not load profile: $error'))),
      data: (profileComplete) {
        if (!profileComplete) {
          return ProfileSetupScreen(
            uid: widget.uid,
            onCompleted: () {
              ref.invalidate(profileCompleteProvider(widget.uid));
              setState(() => _index = 0);
            },
          );
        }
        return Scaffold(
          appBar: AppBar(
            title: _index == 0 && _discoverTitle != null
                ? AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    transitionBuilder: (child, animation) {
                      final offset = Tween<Offset>(
                        begin: const Offset(0, 0.45),
                        end: Offset.zero,
                      ).animate(animation);
                      return SlideTransition(
                        position: offset,
                        child: FadeTransition(opacity: animation, child: child),
                      );
                    },
                    child: Text(_discoverTitle!, key: ValueKey(_discoverTitle)),
                  )
                : null,
          ),
          body: IndexedStack(
            index: _index,
            children: [
              DiscoverScreen(
                uid: widget.uid,
                onTitleChanged: (title) {
                  if (_discoverTitle == title) return;
                  setState(() => _discoverTitle = title);
                },
              ),
              MatchesScreen(uid: widget.uid),
              ProfileScreen(
                uid: widget.uid,
                onCompleted: () {
                  ref.invalidate(profileCompleteProvider(widget.uid));
                  setState(() => _index = 0);
                },
              ),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _index,
            height: 72,
            elevation: 0,
            onDestinationSelected: (index) => setState(() {
              _index = index;
              if (index != 0) _discoverTitle = null;
            }),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.explore),
                label: 'Discover',
              ),
              NavigationDestination(
                icon: Icon(Icons.favorite),
                label: 'Matches',
              ),
              NavigationDestination(icon: Icon(Icons.person), label: 'Profile'),
            ],
          ),
        );
      },
    );
  }
}
