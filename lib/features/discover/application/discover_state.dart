class DiscoverProfile {
  const DiscoverProfile({
    required this.uid,
    required this.fullName,
    required this.age,
    required this.city,
    required this.bio,
    required this.interests,
    required this.lookingFor,
    required this.avatarUrl,
    required this.photoUrls,
    required this.avatarPlaceholder,
  });

  final String uid;
  final String fullName;
  final int? age;
  final String city;
  final String bio;
  final List<String> interests;
  final String lookingFor;
  final String avatarUrl;
  final List<String> photoUrls;
  final String avatarPlaceholder;
}

class DiscoverState {
  const DiscoverState({
    this.hasLoaded = false,
    this.isLoading = false,
    this.isSwiping = false,
    this.error,
    this.notice,
    this.profiles = const [],
  });

  final bool hasLoaded;
  final bool isLoading;
  final bool isSwiping;
  final String? error;
  final String? notice;
  final List<DiscoverProfile> profiles;

  DiscoverState copyWith({
    bool? hasLoaded,
    bool? isLoading,
    bool? isSwiping,
    String? error,
    bool clearError = false,
    String? notice,
    bool clearNotice = false,
    List<DiscoverProfile>? profiles,
  }) {
    return DiscoverState(
      hasLoaded: hasLoaded ?? this.hasLoaded,
      isLoading: isLoading ?? this.isLoading,
      isSwiping: isSwiping ?? this.isSwiping,
      error: clearError ? null : (error ?? this.error),
      notice: clearNotice ? null : (notice ?? this.notice),
      profiles: profiles ?? this.profiles,
    );
  }
}
