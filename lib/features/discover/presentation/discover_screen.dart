import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/connectivity/connectivity_provider.dart';
import '../../../core/widgets/app_error_view.dart';
import '../application/discover_notifier.dart';
import '../application/discover_state.dart';

class DiscoverScreen extends ConsumerStatefulWidget {
  const DiscoverScreen({super.key, required this.uid, this.onTitleChanged});

  final String uid;
  final ValueChanged<String?>? onTitleChanged;

  @override
  ConsumerState<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends ConsumerState<DiscoverScreen>
    with TickerProviderStateMixin {
  int _profileIndex = 0;
  String? _currentUid; // keeps the right card if the list changes
  DiscoverProfile? _acting; // keeps the outgoing card on screen
  String? _flyingAction;
  Offset _from = Offset.zero;
  Offset _to = Offset.zero;

  final _stackKey = GlobalKey();
  final _likeKey = GlobalKey();
  final _closeKey = GlobalKey();
  final ScrollController _scrollController = ScrollController();

  late final AnimationController _exit;
  late final AnimationController _enter;
  late final Animation<double> _fly;
  late final Animation<double> _pop;
  late final Animation<double> _badgeOpacity;
  late final Animation<double> _cardOpacity;
  late final Animation<double> _cardScale;
  late final Animation<double> _rise;

  bool get _isActing => _acting != null;

  @override
  void initState() {
    super.initState();
    _exit = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _enter = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
      value: 1,
    );

    CurvedAnimation part(double begin, double end, Curve curve) =>
        CurvedAnimation(
          parent: _exit,
          curve: Interval(begin, end, curve: curve),
        );

    _fly = part(0, 0.55, Curves.easeInOutCubic);
    _pop = Tween<double>(
      begin: 1,
      end: 2.1,
    ).animate(part(0.15, 0.75, Curves.easeOutBack));
    _badgeOpacity = Tween<double>(
      begin: 1,
      end: 0,
    ).animate(part(0.78, 1, Curves.easeIn));
    _cardOpacity = Tween<double>(
      begin: 1,
      end: 0,
    ).animate(part(0.25, 0.8, Curves.easeInOut));
    _cardScale = Tween<double>(
      begin: 1,
      end: 0.92,
    ).animate(part(0.25, 0.8, Curves.easeInOut));
    _rise = CurvedAnimation(parent: _enter, curve: Curves.easeOutCubic);

    _scrollController.addListener(_updateAppBarTitle);
    _printFirebaseIdToken();
    Future<void>(
      () => ref.read(discoverNotifierProvider.notifier).load(widget.uid),
    );
  }

  Future<void> _printFirebaseIdToken() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      debugPrint('Firebase ID token: no signed-in user');
      return;
    }

    final token = await user.getIdToken();
    debugPrint('Firebase UID: ${user.uid}');
    debugPrint('Firebase ID token: $token');
  }

  void _updateAppBarTitle() {
    final profiles = ref.read(discoverNotifierProvider).profiles;
    if (profiles.isEmpty) return;
    final profile =
        profiles[_profileIndex < profiles.length ? _profileIndex : 0];
    if (!_scrollController.hasClients || _scrollController.offset < 64) {
      widget.onTitleChanged?.call(null);
      return;
    }
    final firstName = profile.fullName.trim().split(RegExp(r'\s+')).first;
    widget.onTitleChanged?.call(
      '$firstName${profile.age == null ? '' : ', ${profile.age}'}',
    );
  }

  @override
  void dispose() {
    _scrollController.removeListener(_updateAppBarTitle);
    _scrollController.dispose();
    _exit.dispose();
    _enter.dispose();
    super.dispose();
  }

  Offset _centerOf(GlobalKey key) {
    final box = key.currentContext!.findRenderObject()! as RenderBox;
    final stack = _stackKey.currentContext!.findRenderObject()! as RenderBox;
    return box.localToGlobal(box.size.center(Offset.zero), ancestor: stack);
  }

  void _showOffline() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('No internet connection. Reconnect and try again.'),
        ),
      );
  }

  Future<void> _act(DiscoverProfile profile, String decision) async {
    if (_isActing) return;
    final connected = await ref.read(connectivityProvider.future);
    if (!mounted) return;
    if (!connected) {
      _showOffline();
      return;
    }
    final stack = _stackKey.currentContext!.findRenderObject()! as RenderBox;

    setState(() {
      _acting = profile;
      _flyingAction = decision;
      _from = _centerOf(decision == 'accept' ? _likeKey : _closeKey);
      _to = stack.size.center(Offset.zero);
    });

    final remainingProfiles = ref
        .read(discoverNotifierProvider)
        .profiles
        .where((item) => item.uid != profile.uid)
        .toList();
    final next = remainingProfiles.isEmpty
        ? null
        : remainingProfiles[_profileIndex < remainingProfiles.length
              ? _profileIndex
              : 0];
    final url = next == null
        ? ''
        : next.photoUrls.isNotEmpty
        ? next.photoUrls.first
        : next.avatarUrl;
    if (url.isNotEmpty) {
      precacheImage(
        CachedNetworkImageProvider(url),
        context,
        onError: (_, _) {},
      );
    }

    // Save in the background; the next card does not wait for it.
    ref
        .read(discoverNotifierProvider.notifier)
        .swipe(actorUid: widget.uid, target: profile, decision: decision)
        .then(
          (_) {},
          onError: (Object _) {
            if (!mounted) return;
            setState(() => _currentUid = profile.uid);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Could not save that swipe.')),
            );
          },
        );

    await _exit.forward(from: 0);
    if (!mounted) return;

    if (_scrollController.hasClients) _scrollController.jumpTo(0);
    _enter.value = 0;
    _exit.reset();
    setState(() {
      _currentUid = next?.uid;
      _acting = null;
      _flyingAction = null;
    });
    widget.onTitleChanged?.call(null);
    _enter.forward();
  }

  Future<void> _refresh() async {
    if (_isActing) return;
    await ref.read(discoverNotifierProvider.notifier).load(widget.uid);
    if (mounted) {
      setState(() {
        _profileIndex = 0;
        _currentUid = null;
      });
      _updateAppBarTitle();
    }
  }

  Widget _buildEmptyState(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return RefreshIndicator(
      onRefresh: _refresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 104,
                    height: 104,
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.explore_off_rounded,
                      size: 52,
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'You’re all caught up',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'There are no more profiles to discover right now.\nPull down to check again.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 22),
                  OutlinedButton.icon(
                    onPressed: _refresh,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Check again'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(connectivityProvider, (previous, next) {
      if (next.value == false && previous?.value != false) _showOffline();
    });
    ref.listen(discoverNotifierProvider, (previous, next) {
      final notice = next.notice;
      if (notice == 'It’s a match!' && previous?.notice != notice) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Row(
                children: [
                  Icon(Icons.favorite_rounded, color: Colors.white),
                  SizedBox(width: 10),
                  Expanded(child: Text('It’s a match!')),
                ],
              ),
              backgroundColor: Theme.of(context).colorScheme.primary,
            ),
          );
          ref.read(discoverNotifierProvider.notifier).dismissNotice();
        });
      }
    });
    final state = ref.watch(discoverNotifierProvider);
    final colors = Theme.of(context).colorScheme;
    final connected = ref.watch(connectivityProvider).value;
    if (connected == false && state.profiles.isEmpty) {
      return const AppErrorView(
        title: 'No internet connection',
        message: 'Reconnect to the internet, then try again.',
      );
    }

    if (!_isActing) {
      if (state.error != null && state.profiles.isEmpty) {
        return AppErrorView(
          title: 'Couldn’t load profiles',
          message: state.error ?? 'Please check your connection and try again.',
          onRetry: _refresh,
        );
      }
      if (!state.hasLoaded || (state.isLoading && state.profiles.isEmpty)) {
        return const Center(child: CircularProgressIndicator());
      }
      if (state.profiles.isEmpty) {
        return _buildEmptyState(context);
      }
    }

    if (!_isActing) {
      final at = state.profiles.indexWhere((p) => p.uid == _currentUid);
      if (at >= 0) _profileIndex = at;
    }
    if (state.profiles.isEmpty) return _buildEmptyState(context);
    if (_profileIndex >= state.profiles.length) _profileIndex = 0;
    final profile = _acting ?? state.profiles[_profileIndex];
    if (!_isActing) _currentUid = profile.uid;
    final declining = _flyingAction == 'decline';

    return Stack(
      key: _stackKey,
      children: [
        Positioned.fill(
          child: RefreshIndicator(
            onRefresh: _refresh,
            // Outer pair: next card rises from the bottom.
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.25),
                end: Offset.zero,
              ).animate(_rise),
              child: FadeTransition(
                opacity: _rise,
                // Inner pair: current card shrinks and fades away.
                child: ScaleTransition(
                  scale: _cardScale,
                  child: FadeTransition(
                    opacity: _cardOpacity,
                    child: ListView(
                      controller: _scrollController,
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(
                        (MediaQuery.sizeOf(context).width * .04)
                            .clamp(16.0, 24.0)
                            .toDouble(),
                        12,
                        (MediaQuery.sizeOf(context).width * .04)
                            .clamp(16.0, 24.0)
                            .toDouble(),
                        104,
                      ),
                      children: [
                        _ProfileHeader(profile: profile),
                        const SizedBox(height: 14),
                        _ProfileImage(profile: profile),
                        if (profile.bio.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          _BioCard(bio: profile.bio),
                        ],
                        for (final url in profile.photoUrls.skip(1)) ...[
                          const SizedBox(height: 14),
                          _SecondaryImage(url: url),
                        ],
                        if (profile.interests.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          _InterestsCard(interests: profile.interests),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        // Buttons pinned to the left and right.
        Positioned(
          left: 28,
          right: 28,
          bottom: 18,
          child: SafeArea(
            top: false,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                SizedBox(
                  key: _closeKey,
                  child: _ActionButton(
                    tooltip: 'Close',
                    icon: Icons.close,
                    backgroundColor: colors.surface,
                    foregroundColor: colors.onSurface,
                    enabled: !_isActing,
                    onPressed: () => _act(profile, 'decline'),
                  ),
                ),
                SizedBox(
                  key: _likeKey,
                  child: _ActionButton(
                    tooltip: 'Like',
                    icon: Icons.favorite,
                    backgroundColor: colors.primary,
                    foregroundColor: colors.onPrimary,
                    enabled: !_isActing,
                    onPressed: () => _act(profile, 'accept'),
                    animateLike: true,
                  ),
                ),
              ],
            ),
          ),
        ),
        // Flying heart or cross: from its button to the center.
        if (_flyingAction != null)
          AnimatedBuilder(
            animation: _exit,
            child: Material(
              color: declining ? colors.surface : colors.primary,
              shape: const CircleBorder(),
              elevation: 10,
              child: Icon(
                declining ? Icons.close : Icons.favorite,
                size: 28,
                color: declining ? colors.onSurface : colors.onPrimary,
              ),
            ),
            builder: (context, child) {
              final t = _fly.value;
              // Curved path: rise first, then swing into the center.
              final control = Offset(_from.dx, _to.dy);
              final position = Offset.lerp(
                Offset.lerp(_from, control, t),
                Offset.lerp(control, _to, t),
                t,
              )!;
              return Positioned(
                left: position.dx - 29,
                top: position.dy - 29,
                width: 58,
                height: 58,
                child: IgnorePointer(
                  child: Opacity(
                    opacity: _badgeOpacity.value,
                    child: Transform.scale(scale: _pop.value, child: child),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.profile});

  final DiscoverProfile profile;

  @override
  Widget build(BuildContext context) {
    final firstName = profile.fullName.trim().split(RegExp(r'\s+')).first;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      '$firstName${profile.age == null ? '' : ', ${profile.age}'}',
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.verified,
                    color: Color(0xFF1DA1F2),
                    size: 22,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProfileImage extends StatelessWidget {
  const _ProfileImage({required this.profile});

  final DiscoverProfile profile;

  @override
  Widget build(BuildContext context) {
    final url = profile.photoUrls.isNotEmpty
        ? profile.photoUrls.first
        : profile.avatarUrl;
    return AspectRatio(
      aspectRatio: 4 / 5,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Stack(
          fit: StackFit.expand,
          children: [
            url.isEmpty
                ? ColoredBox(
                    color: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest,
                    child: const Center(child: Icon(Icons.person, size: 96)),
                  )
                : CachedNetworkImage(
                    imageUrl: url,
                    fit: BoxFit.cover,
                    placeholder: (_, _) => Container(
                      alignment: Alignment.center,
                      child: Image.asset(
                        height: 100,
                        width: 100,
                        'assets/icons/loading-placeholder.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                    errorWidget: (_, _, _) => Image.asset(
                      'assets/icons/failed-placeholder.png',
                      fit: BoxFit.cover,
                    ),
                  ),
            if (profile.city.isNotEmpty)
              Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  height: 72,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, Colors.black87],
                    ),
                  ),
                ),
              ),
            if (profile.city.isNotEmpty)
              Positioned(
                left: 16,
                right: 16,
                bottom: 14,
                child: Row(
                  children: [
                    const Icon(
                      Icons.location_on,
                      color: Colors.white,
                      size: 20,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        profile.city,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SecondaryImage extends StatelessWidget {
  const _SecondaryImage({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 4 / 5,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: CachedNetworkImage(
          imageUrl: url,
          fit: BoxFit.cover,
          placeholder: (_, _) => Container(
            alignment: Alignment.center,
            child: Image.asset(
              height: 100,
              width: 100,
              'assets/icons/loading-placeholder.png',
              fit: BoxFit.contain,
            ),
          ),
          errorWidget: (_, _, _) => Image.asset(
            'assets/icons/failed-placeholder.png',
            fit: BoxFit.cover,
          ),
        ),
      ),
    );
  }
}

class _BioCard extends StatelessWidget {
  const _BioCard({required this.bio});

  final String bio;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Text(
        bio,
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
          fontWeight: FontWeight.w700,
          height: 1.45,
          letterSpacing: 0.1,
        ),
      ),
    );
  }
}

class _InterestsCard extends StatelessWidget {
  const _InterestsCard({required this.interests});

  final List<String> interests;

  static const _interestIcons = <String, IconData>{
    'Music': Icons.music_note,
    'Travel': Icons.flight,
    'Sports': Icons.sports_soccer,
    'Movies': Icons.movie,
    'Reading': Icons.menu_book,
    'Cooking': Icons.restaurant,
    'Fitness': Icons.fitness_center,
    'Spirituality': Icons.self_improvement,
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Interests ✨',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: interests
                .map(
                  (interest) => Chip(
                    avatar: Icon(
                      _interestIcons[interest] ?? Icons.favorite,
                      size: 18,
                    ),
                    label: Text(
                      interest,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    side: BorderSide.none,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 8,
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatefulWidget {
  const _ActionButton({
    required this.tooltip,
    required this.icon,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.enabled,
    required this.onPressed,
    this.animateLike = false,
  });

  final String tooltip;
  final IconData icon;
  final Color backgroundColor;
  final Color foregroundColor;
  final bool enabled;
  final VoidCallback onPressed;
  final bool animateLike;

  @override
  State<_ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<_ActionButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handlePressed() {
    if (!widget.enabled) return;
    if (widget.animateLike) _controller.forward(from: 0);
    widget.onPressed();
  }

  @override
  Widget build(BuildContext context) {
    final icon = ScaleTransition(
      scale: TweenSequence<double>([
        TweenSequenceItem(
          tween: Tween<double>(
            begin: 1,
            end: 1.35,
          ).chain(CurveTween(curve: Curves.easeOut)),
          weight: 45,
        ),
        TweenSequenceItem(
          tween: Tween<double>(
            begin: 1.35,
            end: 1,
          ).chain(CurveTween(curve: Curves.elasticOut)),
          weight: 55,
        ),
      ]).animate(_controller),
      child: Icon(widget.icon),
    );

    return Semantics(
      button: true,
      label: widget.tooltip,
      child: Material(
        color: widget.backgroundColor,
        elevation: 8,
        shadowColor: Colors.black.withValues(alpha: 0.24),
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.enabled ? _handlePressed : null,
          child: SizedBox(
            width: 58,
            height: 58,
            child: IconTheme(
              data: IconThemeData(color: widget.foregroundColor),
              child: widget.animateLike ? icon : Icon(widget.icon),
            ),
          ),
        ),
      ),
    );
  }
}
