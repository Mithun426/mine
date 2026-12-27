import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/connectivity/connectivity_provider.dart';
import '../../../core/widgets/app_error_view.dart';
import '../application/matches_provider.dart';

class MatchesScreen extends ConsumerWidget {
  const MatchesScreen({super.key, required this.uid});

  final String uid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connected = ref.watch(connectivityProvider).value;
    if (connected == false) {
      return const AppErrorView(
        title: 'No internet connection',
        message: 'Reconnect to the internet, then try again.',
      );
    }

    final media = MediaQuery.of(context);
    final horizontalPadding = (media.size.width * .045)
        .clamp(12.0, 20.0)
        .toDouble();
    final matches = ref.watch(matchesProvider(uid));
    return matches.when(
      skipLoadingOnReload: true,
      loading: () => const _MatchesLoading(),
      error: (_, _) => AppErrorView(
        title: 'Couldn’t load matches',
        message: 'Check your connection and try again.',
        onRetry: () => ref.invalidate(matchesProvider(uid)),
      ),
      data: (items) {
        if (items.isEmpty) {
          return const _MatchesMessage(
            icon: Icons.favorite_border_rounded,
            title: 'No matches yet',
            message: 'When two people like each other, they’ll appear here.',
          );
        }
        return RefreshIndicator(
          onRefresh: () async => ref.invalidate(matchesProvider(uid)),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              (media.size.height * .015).clamp(8.0, 12.0).toDouble(),
              horizontalPadding,
              24,
            ),
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  'Matches',
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              for (final match in items)
                _Appear(
                  key: ValueKey('match-${match.matchId}'),
                  child: _MatchCard(match: match),
                ),
            ],
          ),
        );
      },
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

class _MatchCard extends StatelessWidget {
  const _MatchCard({required this.match});

  final MatchProfile match;

  @override
  Widget build(BuildContext context) {
    final trimmedName = match.fullName.trim();
    final firstName = trimmedName.isEmpty
        ? ''
        : trimmedName.split(RegExp(r'\s+')).first;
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
