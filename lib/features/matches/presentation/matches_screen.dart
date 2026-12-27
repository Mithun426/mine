import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/connectivity/connectivity_provider.dart';
import '../../../core/widgets/app_error_view.dart';
import '../application/matches_provider.dart';

class MatchesScreen extends ConsumerStatefulWidget {
  const MatchesScreen({super.key, required this.uid});

  final String uid;

  @override
  ConsumerState<MatchesScreen> createState() => _MatchesScreenState();
}

class _MatchesScreenState extends ConsumerState<MatchesScreen> {
  final Set<String> _handledRequests = {};
  int _saving = 0;

  Future<void> _respond(
    PendingMatchRequest request,
    bool accept,
    Future<void> animation,
  ) async {
    final connected = await ref.read(connectivityProvider.future);
    if (!mounted) return;
    if (!connected) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No internet connection. Reconnect and try again.'),
        ),
      );
      return;
    }
    _saving++;
    final action = accept ? acceptMatchRequest : declineMatchRequest;
    // Save while the card is animating.
    final save = action(
      ref: ref,
      uid: widget.uid,
      actorUid: request.actorUid,
    ).then((_) => true, onError: (Object _) => false);

    await animation;
    if (!mounted) return;
    setState(() => _handledRequests.add(request.actorUid));

    final ok = await save;
    if (!mounted) return;
    setState(() {
      _saving--;
      if (!ok) _handledRequests.remove(request.actorUid);
    });
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Couldn’t save. Please try again.')),
      );
      return;
    }
    ref.invalidate(matchesProvider(widget.uid));
    ref.invalidate(pendingMatchRequestsProvider(widget.uid));
  }

  Widget _title(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      text,
      style: Theme.of(context).textTheme.titleLarge
          ?.copyWith(fontWeight: FontWeight.w800),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final uid = widget.uid;
    final connected = ref.watch(connectivityProvider).value;
    if (connected == false) {
      return const AppErrorView(
        title: 'No internet connection',
        message: 'Reconnect to the internet, then try again.',
      );
    }
    final matches = ref.watch(matchesProvider(uid));
    final pendingRequests = ref.watch(pendingMatchRequestsProvider(uid));
    return matches.when(
      skipLoadingOnReload: true,
      loading: () => const _MatchesLoading(),
      error: (_, _) => AppErrorView(
        title: 'Couldn’t load matches',
        message: 'Check your connection and try again.',
        onRetry: () => ref.invalidate(matchesProvider(uid)),
      ),
      data: (items) => pendingRequests.when(
        skipLoadingOnReload: true,
        loading: () => const _MatchesLoading(),
        error: (_, _) => AppErrorView(
          title: 'Couldn’t load requests',
          message: 'Check your connection and try again.',
          onRetry: () => ref.invalidate(pendingMatchRequestsProvider(uid)),
        ),
        data: (requests) {
          final visible = requests
              .where((r) => !_handledRequests.contains(r.actorUid))
              .toList();
          final busy =
              _saving > 0 || matches.isLoading || pendingRequests.isLoading;
          if (items.isEmpty && visible.isEmpty && !busy) {
            return const _MatchesMessage(
              icon: Icons.favorite_border_rounded,
              title: 'No matches yet',
              message: 'When two people like each other, they’ll appear here.',
            );
          }
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(matchesProvider(uid));
              ref.invalidate(pendingMatchRequestsProvider(uid));
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AnimatedSize(
                    key: const ValueKey('requests-title'),
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOutCubic,
                    child: visible.isEmpty
                        ? const SizedBox(width: double.infinity)
                        : _title('Requests'),
                  ),
                  for (final request in visible)
                    _PendingRequestCard(
                      key: ValueKey('request-${request.actorUid}'),
                      request: request,
                      onRespond: (accept, animation) =>
                          _respond(request, accept, animation),
                    ),
                  if (items.isNotEmpty)
                    KeyedSubtree(
                      key: const ValueKey('matches-title'),
                      child: _title('Matches'),
                    ),
                  for (final match in items)
                    _Appear(
                      key: ValueKey('match-${match.matchId}'),
                      child: _MatchCard(match: match),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Opens up space, fades and slides in when first shown.
class _Appear extends StatelessWidget {
  const _Appear({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
      child: RepaintBoundary(child: child),
      builder: (context, value, child) => ClipRect(
        child: Align(
          alignment: Alignment.topCenter,
          heightFactor: value,
          child: Opacity(
            opacity: value,
            child: Transform.translate(
              offset: Offset(0, -16 * (1 - value)),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class _PendingRequestCard extends StatefulWidget {
  const _PendingRequestCard({
    super.key,
    required this.request,
    required this.onRespond,
  });

  final PendingMatchRequest request;
  final void Function(bool accept, Future<void> animation) onRespond;

  @override
  State<_PendingRequestCard> createState() => _PendingRequestCardState();
}

class _PendingRequestCardState extends State<_PendingRequestCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _exit = AnimationController(vsync: this);
  bool? _accepted;

  @override
  void dispose() {
    _exit.dispose();
    super.dispose();
  }

  void _choose(bool accept) {
    if (_accepted != null) return;
    setState(() => _accepted = accept);
    _exit.duration = Duration(milliseconds: accept ? 850 : 380);
    widget.onRespond(accept, _exit.forward());
  }

  Animation<double> _part(double begin, double end, Curve curve) =>
      CurveTween(curve: Interval(begin, end, curve: curve)).animate(_exit);

  @override
  Widget build(BuildContext context) {
    final request = widget.request;
    final colors = Theme.of(context).colorScheme;
    final name = request.fullName.trim().split(RegExp(r'\s+')).first;
    final accept = _accepted ?? false;
    // Accept: celebrate first, then leave. Decline: leave at once.
    final start = accept ? 0.6 : 0.0;

    final card = Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Row(
                  children: [
                    request.avatarUrl.isEmpty
                        ? const CircleAvatar(
                            radius: 34,
                            child: Icon(Icons.person),
                          )
                        : ClipOval(
                            child: SizedBox(
                              width: 68,
                              height: 68,
                              child: CachedNetworkImage(
                                imageUrl: request.avatarUrl,
                                fit: BoxFit.cover,
                                placeholder: (_, _) => Image.asset(
                                  'assets/icons/loading-placeholder.png',
                                  fit: BoxFit.cover,
                                ),
                                errorWidget: (_, _, _) => Image.asset(
                                  'assets/icons/failed-placeholder.png',
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                          ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$name${request.age == null ? '' : ', ${request.age}'}',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          if (request.city.isNotEmpty) Text(request.city),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _choose(false),
                        child: const Text('Decline'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => _choose(true),
                        child: const Text('Accept'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (accept)
            Positioned.fill(
              child: FadeTransition(
                opacity: _part(0, 0.2, Curves.easeOut),
                child: ColoredBox(
                  color: colors.primaryContainer,
                  child: ScaleTransition(
                    scale: _part(0.05, 0.45, Curves.easeOutBack),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.favorite, size: 48, color: colors.primary),
                        Text(
                          'It’s a match!',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: colors.onPrimaryContainer,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    // Slide and fade out, then close the gap.
    return SizeTransition(
      sizeFactor: Tween<double>(
        begin: 1,
        end: 0,
      ).animate(_part(start == 0 ? 0.35 : 0.75, 1, Curves.easeInOutCubic)),
      alignment: Alignment.topCenter,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: SlideTransition(
          position: Tween<Offset>(
            begin: Offset.zero,
            end: Offset(accept ? 1.1 : -1.1, 0),
          ).animate(_part(start, start == 0 ? 0.7 : 0.9, Curves.easeInCubic)),
          child: FadeTransition(
            opacity: Tween<double>(
              begin: 1,
              end: 0,
            ).animate(_part(start, start == 0 ? 0.7 : 0.9, Curves.easeIn)),
            child: RepaintBoundary(child: card),
          ),
        ),
      ),
    );
  }
}

class _MatchCard extends StatelessWidget {
  const _MatchCard({required this.match});

  final MatchProfile match;

  @override
  Widget build(BuildContext context) {
    final firstName = match.fullName.trim().split(RegExp(r'\s+')).first;
    final matchedDate = match.matchedAt == null
        ? 'Date unavailable'
        : DateFormat.yMMMd().format(match.matchedAt!);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: SizedBox(
                  width: 78,
                  height: 78,
                  child: match.avatarUrl.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: match.avatarUrl,
                          fit: BoxFit.cover,
                          placeholder: (_, _) => Image.asset(
                            'assets/icons/loading-placeholder.png',
                            fit: BoxFit.cover,
                          ),
                          errorWidget: (_, _, _) => Image.asset(
                            'assets/icons/failed-placeholder.png',
                            fit: BoxFit.cover,
                          ),
                        )
                      : const ColoredBox(
                          color: Color(0xFFEDE9EF),
                          child: Center(child: Icon(Icons.person_outline)),
                        ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$firstName${match.age == null ? '' : ', ${match.age}'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    Text(match.city.isEmpty ? 'City unavailable' : match.city),
                    const SizedBox(height: 6),
                    Text('Matched $matchedDate'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MatchesLoading extends StatelessWidget {
  const _MatchesLoading();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 14),
          Text('Finding your matches…'),
        ],
      ),
    );
  }
}

class _MatchesMessage extends StatelessWidget {
  const _MatchesMessage({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 42, color: theme.colorScheme.primary),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
