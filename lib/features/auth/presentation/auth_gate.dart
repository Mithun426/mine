import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/connectivity/connectivity_provider.dart';
import '../../../core/widgets/connectivity_banner.dart';
import '../../../core/providers/firebase_providers.dart';
import '../../discover/presentation/discover_screen.dart';
import '../../matches/presentation/matches_screen.dart';
import '../../profile/application/profile_notifier.dart';
import '../../profile/presentation/profile_screen.dart';
import '../../profile/presentation/profile_setup_screen.dart';
import '../../matches/application/matches_provider.dart';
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
      data: (uid) {
        if (uid == null) return const AuthScreen();
        return _AuthenticatedShell(uid: uid);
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
  int _index = 0;
  int _profileViewKey = 0;
  String? _discoverTitle;
  bool? _lastConnected;
  ProviderSubscription<AsyncValue<bool>>? _connectivitySubscription;
  ProviderSubscription<AsyncValue<List<MatchProfile>>>? _matchesSubscription;
  Set<String> _knownMatchIds = {};
  bool _matchesInitialized = false;

  @override
  void initState() {
    super.initState();
    _connectivitySubscription = ref.listenManual(connectivityProvider, (
      previous,
      next,
    ) {
      final connected = next.value;
      if (connected == null || connected == _lastConnected) return;
      _lastConnected = connected;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final messenger = ScaffoldMessenger.maybeOf(context);
        if (messenger == null) return;
        if (connected) {
          messenger.hideCurrentSnackBar();
          return;
        }
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.wifi_off_rounded, color: Colors.white),
                SizedBox(width: 10),
                Text('You’re offline'),
              ],
            ),
            duration: Duration(days: 1),
          ),
        );
      });
    });
    _matchesSubscription = ref.listenManual(matchesProvider(widget.uid), (
      previous,
      next,
    ) {
      final matches = next.value;
      if (matches == null) return;
      final ids = matches.map((match) => match.matchId).toSet();
      if (!_matchesInitialized) {
        _knownMatchIds = ids;
        _matchesInitialized = true;
        return;
      }
      final added = ids.difference(_knownMatchIds);
      _knownMatchIds = ids;
      if (added.isEmpty || !mounted) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.favorite_rounded, color: Colors.white),
                SizedBox(width: 10),
                Expanded(child: Text('You have a new match!')),
              ],
            ),
          ),
        );
      });
    });
  }

  @override
  void dispose() {
    _connectivitySubscription?.close();
    _matchesSubscription?.close();
    super.dispose();
  }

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
          return ConnectivityBanner(
            child: ProfileSetupScreen(
              uid: widget.uid,
              onCompleted: () {
                ref.invalidate(profileCompleteProvider(widget.uid));
                setState(() => _index = 0);
              },
            ),
          );
        }
        return ConnectivityBanner(
          child: Scaffold(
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
                          child: FadeTransition(
                            opacity: animation,
                            child: child,
                          ),
                        );
                      },
                      child: Text(
                        _discoverTitle!,
                        key: ValueKey(_discoverTitle),
                      ),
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
                  key: ValueKey(_profileViewKey),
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
                _profileViewKey++;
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
                NavigationDestination(
                  icon: Icon(Icons.person),
                  label: 'Profile',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
