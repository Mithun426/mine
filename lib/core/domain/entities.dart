class ProfileEntity {
  const ProfileEntity({
    required this.uid,
    required this.fullName,
    required this.gender,
    required this.city,
    required this.bio,
    required this.avatarUrl,
    required this.avatarPlaceholder,
    required this.interests,
    required this.lookingFor,
    required this.photoUrls,
    required this.age,
    required this.onboardingComplete,
    required this.onboardingStep,
  });

  final String uid;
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
  final bool onboardingComplete;
  final int onboardingStep;
}

class DiscoverProfileEntity {
  const DiscoverProfileEntity({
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

class MatchProfileEntity {
  const MatchProfileEntity({
    required this.matchId,
    required this.uid,
    required this.fullName,
    required this.age,
    required this.city,
    required this.avatarUrl,
    required this.avatarPlaceholder,
    required this.matchedAt,
  });

  final String matchId;
  final String uid;
  final String fullName;
  final int? age;
  final String city;
  final String avatarUrl;
  final String avatarPlaceholder;
  final DateTime? matchedAt;
}

class PendingMatchRequestEntity {
  const PendingMatchRequestEntity({
    required this.actorUid,
    required this.fullName,
    required this.age,
    required this.city,
    required this.avatarUrl,
  });

  final String actorUid;
  final String fullName;
  final int? age;
  final String city;
  final String avatarUrl;
}
