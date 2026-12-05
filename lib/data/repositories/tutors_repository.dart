import 'package:cloud_firestore/cloud_firestore.dart';

import '../../data//datasources/find_tutors_mock_data.dart';
import '../../data//datasources/tutor_profile_mock_data.dart';

/// غيّري القيمة دي لـ true لو عايزة تشتغلي على الـ Mock Data من غير Firebase.
const bool useMockData = false;

/// الشاشات بتتعامل مع الـ Repository بس، ومتعرفش البيانات جاية منين.
abstract class TutorsRepository {
  Future<List<TutorListItem>> getTutors();

  /// بترجّع null لو المدرّس مش موجود.
  Future<TutorProfileData?> getTutorProfile(String id);
}

/// النسخة الحالية المستخدمة في كل التطبيق (Mock أو Firestore).
final TutorsRepository tutorsRepository = useMockData
    ? MockTutorsRepository()
    : FirestoreTutorsRepository();

class MockTutorsRepository implements TutorsRepository {
  @override
  Future<List<TutorListItem>> getTutors() async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    return FindTutorsMockData.tutors;
  }

  @override
  Future<TutorProfileData?> getTutorProfile(String id) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    return id == TutorProfileMockData.marcus.id
        ? TutorProfileMockData.marcus
        : null;
  }
}

class FirestoreTutorsRepository implements TutorsRepository {
  FirestoreTutorsRepository({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  static const Duration _timeout = Duration(seconds: 15);

  CollectionReference<Map<String, dynamic>> get _tutors =>
      _db.collection('tutors');

  @override
  Future<List<TutorListItem>> getTutors() async {
    final snapshot = await _tutors.get().timeout(_timeout);
    return snapshot.docs
        .map((doc) => TutorListItem.fromMap(doc.id, doc.data()))
        .toList();
  }

  @override
  Future<TutorProfileData?> getTutorProfile(String id) async {
    final doc = await _tutors.doc(id).get().timeout(_timeout);
    final data = doc.data();
    if (!doc.exists || data == null) return null;

    final reviewsSnapshot = await _tutors
        .doc(id)
        .collection('reviews')
        .orderBy('createdAt', descending: true)
        .get()
        .timeout(_timeout);

    final reviews = reviewsSnapshot.docs
        .map((d) => StudentReview.fromMap(d.data()))
        .toList();

    return TutorProfileData.fromMap(doc.id, data, reviews: reviews);
  }
}
