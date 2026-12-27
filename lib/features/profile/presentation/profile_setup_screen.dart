import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/providers/firebase_providers.dart';

class ProfileSetupScreen extends ConsumerStatefulWidget {
  const ProfileSetupScreen({
    super.key,
    required this.uid,
    required this.onCompleted,
  });

  final String uid;
  final VoidCallback onCompleted;

  @override
  ConsumerState<ProfileSetupScreen> createState() =>
      _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends ConsumerState<ProfileSetupScreen> {
  final _name = TextEditingController();
  final _city = TextEditingController();
  final _bio = TextEditingController();
  final List<String> _interests = const [
    'Music',
    'Travel',
    'Sports',
    'Movies',
    'Reading',
    'Cooking',
    'Fitness',
    'Spirituality',
  ];
  final Set<String> _selectedInterests = {};
  String _gender = '';
  String _lookingFor = '';
  int _step = 0;
  bool _loading = true;
  bool _saving = false;
  String? _error;
  final List<XFile> _selectedImages = [];
  final List<String> _existingUrls = [];

  @override
  void initState() {
    super.initState();
    _loadDraft();
  }

  @override
  void dispose() {
    _name.dispose();
    _city.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _loadDraft() async {
    final firestore = ref.read(firebaseFirestoreProvider);
    final snapshot =
        await firestore.collection('profiles').doc(widget.uid).get();
    final data = snapshot.data();
    if (data != null) {
      _name.text = data['fullName']?.toString() ?? '';
      _city.text = data['city']?.toString() ?? '';
      _bio.text = data['bio']?.toString() ?? '';
      _gender = data['gender']?.toString() ?? '';
      _lookingFor = data['lookingFor']?.toString() ?? '';
      _selectedInterests
        ..clear()
        ..addAll(
          (data['interests'] as List<dynamic>? ?? const [])
              .map((value) => value.toString()),
        );
      _existingUrls
        ..clear()
        ..addAll(
          (data['photoUrls'] as List<dynamic>? ?? const [])
              .map((value) => value.toString())
              .where((value) => value.isNotEmpty),
        );
      _step = data['onboardingStep'] == 2 ? 1 : 0;
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _saveDraftAndContinue() async {
    if (_name.text.trim().isEmpty ||
        _gender.isEmpty ||
        _city.text.trim().isEmpty ||
        _lookingFor.isEmpty) {
      setState(() => _error =
          'Name, gender, city, and who you are interested in are required.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(firebaseFirestoreProvider).collection('profiles').doc(
            widget.uid,
          ).set({
        'fullName': _name.text.trim(),
        'gender': _gender,
        'city': _city.text.trim(),
        'bio': _bio.text.trim(),
        'interests': _selectedInterests.toList(),
        'lookingFor': _lookingFor,
        'onboardingComplete': false,
        'onboardingStep': 2,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      await ref.read(firebaseFirestoreProvider).collection('users').doc(
            widget.uid,
          ).set({
        'onboardingComplete': false,
        'onboardingStep': 2,
      }, SetOptions(merge: true));
      if (mounted) setState(() => _step = 1);
    } on FirebaseException catch (error) {
      setState(() => _error = error.message ?? error.code);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickImages() async {
    final files = await ImagePicker().pickMultiImage(
      imageQuality: 85,
      maxWidth: 1600,
    );
    if (files.isEmpty) return;
    setState(() {
      _selectedImages
        ..clear()
        ..addAll(files.take(6));
      _error = null;
    });
  }

  Future<void> _completeSetup() async {
    if (_existingUrls.isEmpty && _selectedImages.isEmpty) {
      setState(() => _error = 'Add at least one photo to complete setup.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final uploadedUrls = <String>[];
      for (var i = 0; i < _selectedImages.length; i++) {
        final bytes = await _selectedImages[i].readAsBytes();
        final ref = FirebaseStorage.instance.ref(
          'profile_photos/${widget.uid}/${DateTime.now().millisecondsSinceEpoch}_$i.jpg',
        );
        await ref.putData(
          bytes,
          SettableMetadata(contentType: 'image/jpeg'),
        );
        uploadedUrls.add(await ref.getDownloadURL());
      }
      final photoUrls = [..._existingUrls, ...uploadedUrls];
      final firestore = ref.read(firebaseFirestoreProvider);
      final batch = firestore.batch();
      final profileRef = firestore.collection('profiles').doc(widget.uid);
      final userRef = firestore.collection('users').doc(widget.uid);
      batch.set(profileRef, {
        'fullName': _name.text.trim(),
        'gender': _gender,
        'city': _city.text.trim(),
        'bio': _bio.text.trim(),
        'interests': _selectedInterests.toList(),
        'lookingFor': _lookingFor,
        'photoUrls': photoUrls,
        'avatarUrl': photoUrls.first,
        'avatarPlaceholder': '',
        'onboardingComplete': true,
        'onboardingStep': 2,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      batch.set(userRef, {
        'onboardingComplete': true,
        'onboardingStep': 2,
        'profileSetupCompletedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      await batch.commit();
      widget.onCompleted();
    } on FirebaseException catch (error) {
      setState(() => _error = error.message ?? error.code);
    } catch (_) {
      setState(() => _error = 'Could not complete profile setup.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(_step == 0 ? 'Set up your profile' : 'Add photos'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            LinearProgressIndicator(
              value: _step == 0 ? 0.5 : 1,
              minHeight: 4,
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: _step == 0 ? _buildDetailsStep() : _buildPhotosStep(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailsStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('About you',
            style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 20),
        TextField(
          controller: _name,
          decoration: const InputDecoration(labelText: 'First name'),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _gender.isEmpty ? null : _gender,
          decoration: const InputDecoration(labelText: 'Gender'),
          items: const ['Female', 'Male', 'Non-binary', 'Other']
              .map((value) => DropdownMenuItem(value: value, child: Text(value)))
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
        Text('Interested in',
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: ['Women', 'Men', 'Everyone']
              .map((value) => ChoiceChip(
                    label: Text(value),
                    selected: _lookingFor == value,
                    onSelected: (_) => setState(() => _lookingFor = value),
                  ))
              .toList(),
        ),
        const SizedBox(height: 16),
        Text('My interests',
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: _interests
              .map((value) => FilterChip(
                    label: Text(value),
                    selected: _selectedInterests.contains(value),
                    onSelected: (selected) => setState(() {
                      if (selected) {
                        _selectedInterests.add(value);
                      } else {
                        _selectedInterests.remove(value);
                      }
                    }),
                  ))
              .toList(),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!,
              style:
                  TextStyle(color: Theme.of(context).colorScheme.error)),
        ],
        const SizedBox(height: 24),
        FilledButton(
          onPressed: _saving ? null : _saveDraftAndContinue,
          child: _saving
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Next'),
        ),
      ],
    );
  }

  Widget _buildPhotosStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Choose your photos',
            style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        const Text('Add at least one photo. You can select up to 6.'),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: _saving ? null : _pickImages,
          icon: const Icon(Icons.add_photo_alternate_outlined),
          label: const Text('Select photos'),
        ),
        const SizedBox(height: 16),
        if (_existingUrls.isNotEmpty ||
            _selectedImages.isNotEmpty)
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            children: [
              ..._existingUrls.map((url) => ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(url, fit: BoxFit.cover),
                  )),
              ..._selectedImages.map((file) => FutureBuilder(
                    future: file.readAsBytes(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) {
                        return const ColoredBox(
                            color: Color(0x11000000),
                            child: Center(child: CircularProgressIndicator()));
                      }
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.memory(
                          snapshot.data!,
                          fit: BoxFit.cover,
                        ),
                      );
                    },
                  )),
            ],
          ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!,
              style:
                  TextStyle(color: Theme.of(context).colorScheme.error)),
        ],
        const SizedBox(height: 24),
        FilledButton(
          onPressed: _saving ? null : _completeSetup,
          child: _saving
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Set up profile'),
        ),
        TextButton(
          onPressed: _saving ? null : () => setState(() => _step = 0),
          child: const Text('Back'),
        ),
      ],
    );
  }
}
