import 'package:cloud_firestore/cloud_firestore.dart';

class UserService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> createUserProfile({
    required String uid,
    required String fullName,
    required String email,
  }) async {
    await _firestore.collection('users').doc(uid).set({
      'fullName': fullName,
      'email': email,
      'university': '',
      'major': '',
      'bio': '',
      'teachSkills': [],
      'learnSkills': [],
      'availability': {},
      'pointsBalance': 10,
      'ratingAverage': 0.0,
      'ratingCount': 0,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
