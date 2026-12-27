class ProfileState {
  const ProfileState({
    this.uid,
    this.isLoading = false,
    this.isSaving = false,
    this.loaded = false,
    this.saved = false,
    this.error,
    this.fullName = '',
    this.gender = '',
    this.city = '',
    this.bio = '',
    this.avatarUrl = '',
    this.avatarPlaceholder = 'avatar_1',
    this.interests = const [],
    this.lookingFor = '',
    this.photoUrls = const [],
    this.age,
  });

  final String? uid;
  final bool isLoading;
  final bool isSaving;
  final bool loaded;
  final bool saved;
  final String? error;
  final String fullName;
  final String gender;
  final String city;
  final String bio;
  final String avatarUrl;
  final String avatarPlaceholder;
  final List<String> interests;
  final String lookingFor;
  final List<String> photoUrls;
  final int? age;

  ProfileState copyWith({
    String? uid,
    bool? isLoading,
    bool? isSaving,
    bool? loaded,
    bool? saved,
    String? error,
    bool clearError = false,
    String? fullName,
    String? gender,
    String? city,
    String? bio,
    String? avatarUrl,
    String? avatarPlaceholder,
    List<String>? interests,
    String? lookingFor,
    List<String>? photoUrls,
    int? age,
  }) {
    return ProfileState(
      uid: uid ?? this.uid,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      loaded: loaded ?? this.loaded,
      saved: saved ?? false,
      error: clearError ? null : (error ?? this.error),
      fullName: fullName ?? this.fullName,
      gender: gender ?? this.gender,
      city: city ?? this.city,
      bio: bio ?? this.bio,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      avatarPlaceholder: avatarPlaceholder ?? this.avatarPlaceholder,
      interests: interests ?? this.interests,
      lookingFor: lookingFor ?? this.lookingFor,
      photoUrls: photoUrls ?? this.photoUrls,
      age: age ?? this.age,
    );
  }
}
