// بيانات شاشة Find Tutors: الـ Model (بيتبني من Firestore) + Mock Data احتياطية.

class TutorListItem {
  final String id;
  final String name;
  final String university;
  final String major;
  final double rating;
  final int reviewsCount;
  final int pricePerHour; // Tutor session price (points per hour)
  final List<String> skills;
  final bool isVerified;
  final bool isOnline;
  final bool availableThisWeek;
  final String? imageUrl; // لو null بنعرض الحروف الأولى

  const TutorListItem({
    required this.id,
    required this.name,
    required this.university,
    required this.major,
    required this.rating,
    required this.reviewsCount,
    required this.pricePerHour,
    required this.skills,
    this.isVerified = false,
    this.isOnline = false,
    this.availableThisWeek = true,
    this.imageUrl,
  });

  /// بيبني المدرّس من Document في Collection `tutors`.
  /// الـ skills في Firestore عبارة عن [{name, iconKey, isExpert}]،
  /// وهنا بناخد الأسماء بس.
  factory TutorListItem.fromMap(String id, Map<String, dynamic> map) {
    final rawSkills = (map['skills'] as List<dynamic>? ?? const []);
    final skillNames = rawSkills
        .map((e) => (e as Map<String, dynamic>)['name'] as String? ?? '')
        .where((name) => name.isNotEmpty)
        .toList();

    return TutorListItem(
      id: id,
      name: map['name'] as String? ?? '',
      university: map['university'] as String? ?? '',
      major: map['major'] as String? ?? '',
      rating: (map['rating'] as num?)?.toDouble() ?? 0,
      reviewsCount: (map['reviewsCount'] as num?)?.toInt() ?? 0,
      pricePerHour: (map['pricePerHour'] as num?)?.toInt() ?? 0,
      skills: skillNames,
      isVerified: map['isVerified'] as bool? ?? false,
      isOnline: map['isOnline'] as bool? ?? false,
      availableThisWeek: map['availableThisWeek'] as bool? ?? true,
      imageUrl: map['imageUrl'] as String?,
    );
  }

  String get subtitle => '$university • $major';
}

enum TutorSort { topRated, mostReviewed, lowestPrice }

extension TutorSortLabel on TutorSort {
  String get label {
    switch (this) {
      case TutorSort.topRated:
        return 'Top rated';
      case TutorSort.mostReviewed:
        return 'Most reviewed';
      case TutorSort.lowestPrice:
        return 'Lowest price';
    }
  }
}

class FindTutorsMockData {
  FindTutorsMockData._();

  static const String searchHint = 'Search for a skill or tutor (e.g. Python)';
  static const String sampleEmptyQuery = 'Quantum Computing';

  // Mock احتياطي (بيستخدمه MockTutorsRepository لو useMockData = true)
  static const List<TutorListItem> tutors = [
    TutorListItem(
      id: 'marcus-vance',
      name: 'Marcus Vance',
      university: 'Stanford',
      major: 'B.S. Computer Science',
      rating: 4.9,
      reviewsCount: 32,
      pricePerHour: 10,
      skills: ['Python', 'Data Structures', 'Git'],
      isOnline: true,
    ),
    TutorListItem(
      id: 'sophia-patel',
      name: 'Sophia Patel',
      university: 'Stanford',
      major: 'Cognitive Science',
      rating: 5.0,
      reviewsCount: 41,
      pricePerHour: 10,
      skills: ['UI Design', 'Figma', 'User Research'],
      isVerified: true,
      isOnline: true,
    ),
    TutorListItem(
      id: 'david-kim',
      name: 'David Kim',
      university: 'Stanford',
      major: 'Mechanical Engineering',
      rating: 4.8,
      reviewsCount: 18,
      pricePerHour: 10,
      skills: ['Physics I', 'Calculus II', 'MATLAB'],
      availableThisWeek: false,
    ),
  ];
}
