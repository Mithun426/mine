import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/auth_notifier.dart';
import '../../../core/connectivity/connectivity_provider.dart';
import '../../../core/widgets/app_error_view.dart';
import '../application/profile_notifier.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key, required this.uid, this.onCompleted});

  final String uid;
  final VoidCallback? onCompleted;

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _fullName = TextEditingController();
  final _city = TextEditingController();
  final _bio = TextEditingController();
  String _gender = '';
  String _lookingFor = '';
  final Set<String> _interests = {};
  bool _editing = false;
  bool _hydrated = false;

  static const _interestOptions = [
    'Music',
    'Travel',
    'Sports',
    'Movies',
    'Reading',
    'Cooking',
    'Fitness',
    'Spirituality',
  ];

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
  static const _lookingForIcons = <String, IconData>{
    'Women': Icons.female,
    'Men': Icons.male,
    'Everyone': Icons.groups,
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(profileNotifierProvider.notifier).load(widget.uid);
    });
  }

  @override
  void didUpdateWidget(ProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.uid != widget.uid) {
      _hydrated = false;
      _editing = false;
      _fullName.clear();
      _city.clear();
      _bio.clear();
      _gender = '';
      _lookingFor = '';
      _interests.clear();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref.read(profileNotifierProvider.notifier).load(widget.uid);
      });
    }
  }

  @override
  void dispose() {
    _fullName.dispose();
    _city.dispose();
    _bio.dispose();
    super.dispose();
  }

  void _hydrate(dynamic state) {
    if (_hydrated || !state.loaded || state.uid != widget.uid) return;
    _hydrated = true;
    _fullName.text = state.fullName as String;
    _city.text = state.city as String;
    _bio.text = state.bio as String;
    _gender = state.gender as String;
    _lookingFor = state.lookingFor as String;
    _interests
      ..clear()
      ..addAll((state.interests as List<String>).cast<String>());
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(profileNotifierProvider);
    if (!_hydrated && state.loaded && state.uid == widget.uid) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _hydrate(state));
      });
    }
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.error != null && !state.loaded) {
      return AppErrorView(
        title: 'Couldn’t load profile',
        message: state.error!,
        onRetry: () =>
            ref.read(profileNotifierProvider.notifier).load(widget.uid),
      );
    }

    if (_editing) return _buildEdit(context, state);
    return _buildView(context, state);
  }

  Widget _buildView(BuildContext context, dynamic state) {
    final photos = (state.photoUrls as List<String>);
    final fallback = state.avatarUrl as String;
    final images = photos.isNotEmpty
        ? photos
        : (fallback.isNotEmpty ? [fallback] : <String>[]);
    final name = (state.fullName as String).trim();
    final displayName = name.isEmpty
        ? 'Your name'
        : '$name${state.age == null ? '' : ', ${state.age}'}';

    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: () =>
                ref.read(profileNotifierProvider.notifier).load(widget.uid),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
              children: [
                Center(
                  child: images.isEmpty
                      ? CircleAvatar(
                          radius: 62,
                          backgroundColor: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest,
                          child: Icon(
                            Icons.person_rounded,
                            size: 62,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                        )
                      : ClipOval(
                          child: SizedBox(
                            width: 124,
                            height: 124,
                            child: CachedNetworkImage(
                              imageUrl: images.first,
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
                ),
                const SizedBox(height: 16),
                Text(
                  displayName,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                if ((state.city as String).trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        size: 18,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        (state.city as String).trim(),
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 32),
                _section(
                  title: 'Settings',
                  children: [
                    _menuTile(
                      context,
                      icon: Icons.edit_outlined,
                      title: 'Edit profile',
                      subtitle: 'Update your photos and details',
                      onTap: () => setState(() => _editing = true),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _section(
                  title: 'Help',
                  children: [
                    _menuTile(
                      context,
                      icon: Icons.help_outline_rounded,
                      title: 'Help & support',
                      subtitle: 'Get assistance and answers',
                      onTap: () => showDialog<void>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Help & support'),
                          content: const Text(
                            'Need assistance? Contact support from the app help center.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('Close'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(20, 8, 20, 18),
          child: SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _confirmLogout(context, ref),
              icon: const Icon(Icons.logout),
              label: const Text('Logout'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        final scheme = Theme.of(dialogContext).colorScheme;
        return Dialog(
          insetPadding: const EdgeInsets.symmetric(horizontal: 28),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: scheme.errorContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.logout_rounded,
                    color: scheme.error,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Log out?',
                  style: Theme.of(dialogContext).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text(
                  'You’ll need to sign in again to continue.',
                  textAlign: TextAlign.center,
                  style: Theme.of(dialogContext).textTheme.bodyMedium
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(dialogContext).pop(false),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: scheme.error,
                          foregroundColor: scheme.onError,
                        ),
                        onPressed: () => Navigator.of(dialogContext).pop(true),
                        child: const Text('Log out'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );

    if (confirmed == true) {
      await ref.read(authNotifierProvider.notifier).logout();
    }
  }

  Widget _menuTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    String? subtitle,
    required VoidCallback onTap,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: colorScheme.onPrimaryContainer),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: subtitle == null ? null : Text(subtitle),
      trailing: Icon(
        Icons.chevron_right_rounded,
        color: colorScheme.onSurfaceVariant,
      ),
      onTap: onTap,
    );
  }

  Widget _section({required String title, required List<Widget> children}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
        Material(
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    indent: 74,
                    color: Theme.of(context).colorScheme.outlineVariant,
                  ),
                children[i],
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEdit(BuildContext context, dynamic state) {
    final media = MediaQuery.of(context);
    final horizontalPadding = (media.size.width * .045)
        .clamp(16.0, 24.0)
        .toDouble();
    final notifier = ref.read(profileNotifierProvider.notifier);
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: horizontalPadding,
        vertical: (media.size.height * .025).clamp(16.0, 24.0).toDouble(),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: (media.size.width * .92).clamp(0.0, 520.0),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Edit profile',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _fullName,
                decoration: const InputDecoration(labelText: 'First name'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _gender.isEmpty ? null : _gender,
                decoration: const InputDecoration(labelText: 'Gender'),
                items: const ['Female', 'Male', 'Non-binary', 'Other']
                    .map(
                      (value) =>
                          DropdownMenuItem(value: value, child: Text(value)),
                    )
                    .toList(),
                onChanged: (value) => setState(() => _gender = value ?? ''),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _city,
                decoration: const InputDecoration(labelText: 'City'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _bio,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'About me'),
              ),
              const SizedBox(height: 16),
              Text(
                'Interested in',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Wrap(
                spacing: 8,
                children: ['Women', 'Men', 'Everyone']
                    .map(
                      (value) => ChoiceChip(
                        label: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(_lookingForIcons[value], size: 18),
                            const SizedBox(width: 6),
                            Text(value),
                          ],
                        ),
                        selected: _lookingFor == value,
                        onSelected: (_) => setState(() => _lookingFor = value),
                        showCheckmark: false,
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 16),
              Text('Interests', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _interestOptions
                    .map(
                      (value) => FilterChip(
                        label: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(_interestIcons[value], size: 18),
                            const SizedBox(width: 6),
                            Text(value),
                          ],
                        ),
                        selected: _interests.contains(value),
                        showCheckmark: false,
                        side: BorderSide(
                          color: _interests.contains(value)
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context).colorScheme.outlineVariant,
                          width: _interests.contains(value) ? 2 : 1,
                        ),
                        selectedColor: Theme.of(context)
                            .colorScheme
                            .primaryContainer,
                        backgroundColor: Theme.of(context).colorScheme.surface,
                        onSelected: (selected) => setState(() {
                          if (selected) {
                            _interests.add(value);
                          } else {
                            _interests.remove(value);
                          }
                        }),
                      ),
                    )
                    .toList(),
              ),
              if (state.error != null) ...[
                const SizedBox(height: 12),
                Text(
                  state.error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: 24),
              FilledButton(
                onPressed: state.isSaving
                    ? null
                    : () async {
                        final connected = await ref.read(
                          connectivityProvider.future,
                        );
                        if (!context.mounted) return;
                        if (!connected) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'No internet connection. Reconnect and try again.',
                              ),
                            ),
                          );
                          return;
                        }
                        await notifier.save(
                          uid: widget.uid,
                          fullName: _fullName.text,
                          gender: _gender,
                          city: _city.text,
                          bio: _bio.text,
                          avatarUrl: state.avatarUrl as String,
                          avatarPlaceholder: '',
                          interests: _interests.toList(),
                          lookingFor: _lookingFor,
                          photoUrls: state.photoUrls as List<String>,
                        );
                        if (!context.mounted) return;
                        final latest = ref.read(profileNotifierProvider);
                        if (latest.error != null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Couldn’t update profile: ${latest.error}',
                              ),
                            ),
                          );
                          return;
                        }
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Profile updated successfully'),
                          ),
                        );
                        setState(() => _editing = false);
                      },
                child: const Text('Save changes'),
              ),
              TextButton(
                onPressed: () => setState(() => _editing = false),
                child: const Text('Cancel'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
