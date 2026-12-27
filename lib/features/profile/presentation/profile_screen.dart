import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/auth_notifier.dart';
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
    Future<void>(
      () => ref.read(profileNotifierProvider.notifier).load(widget.uid),
    );
  }

  @override
  void dispose() {
    _fullName.dispose();
    _city.dispose();
    _bio.dispose();
    super.dispose();
  }

  void _hydrate(dynamic state) {
    if (_hydrated || !state.loaded) return;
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
    if (!_hydrated && state.loaded) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _hydrate(state));
      });
    }
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.error != null && !state.loaded) {
      return Center(child: Text(state.error!));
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
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
              children: [
                Center(
                  child: CircleAvatar(
                    radius: 58,
                    backgroundColor: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest,
                    backgroundImage: images.isEmpty
                        ? null
                        : NetworkImage(images.first),
                    child: images.isEmpty
                        ? Icon(
                            Icons.person,
                            size: 58,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  displayName,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 30),
                Text(
                  'Settings',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.only(left: 16),
                  child: _menuTile(
                    context,
                    icon: Icons.edit_outlined,
                    title: 'Edit profile',
                    onTap: () => setState(() => _editing = true),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Help',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                _menuTile(
                  context,
                  icon: Icons.help_outline,
                  title: 'Help & support',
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
          ),
        ),
        SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => ref.read(authNotifierProvider.notifier).logout(),
              icon: const Icon(Icons.logout),
              label: const Text('Logout'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _menuTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }

  Widget _buildEdit(BuildContext context, dynamic state) {
    final notifier = ref.read(profileNotifierProvider.notifier);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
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
                        if (mounted) setState(() => _editing = false);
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
