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


  Future<bool> createUserProfileIfMissing({
    required String uid,
    required String name,
    required String email,
  }) async {
    final userDoc = _firestore.collection('users').doc(uid);

    final snapshot = await userDoc.get();

    // Profile already exists: this is an existing user.
    if (snapshot.exists) {
      return false;
    }

    // No profile exists: create one for this new user.
    await createUserProfile(
      uid: uid,
      fullName: name,
      email: email,
    );

    return true;
  }


}
