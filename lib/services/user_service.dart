import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:skillswap/models/user_profile_model.dart';
class UserService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;


  Future<void> createUserProfile({
    required String uid,
    required String fullName,
    required String email,
  }) async {
    await _firestore.collection('users').doc(uid).set({
      'name': fullName,
      'email': email,
      'university': '',
      'major': '',
      'teachSkills': [],
      'learnSkills': [],
      'pointsBalance': 10,
      'isSetupComplete': false,
      'isTutor': false,
      'ratingAverage': 0.0,
      'ratingCount': 0,
      'teachingInfo': {
        'pricePerHour': 0,
        'availability': <String, dynamic>{},
        'about': '',
      },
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

  Future<void> updateUserSkills({
    required String uid,
    required List<String> teachSkills,
    required List<String> learnSkills,
  }) async {
    await _firestore.collection('users').doc(uid).update({
      'teachSkills': teachSkills,
      'learnSkills': learnSkills,
      'isSetupComplete': true,
    });
  }
  Future<bool> isSetupComplete(String uid) async {
    final snapshot = await _firestore
        .collection('users')
        .doc(uid)
        .get();

    if (!snapshot.exists) return false;

    return snapshot.data()?['isSetupComplete'] == true;
  }

  Future<UserProfile?> getUserProfile(String uid) async {
    final snapshot = await _firestore.collection('users').doc(uid).get();

    if (!snapshot.exists || snapshot.data() == null) {
      return null;
    }

    return UserProfile.fromMap(uid, snapshot.data()!);
  }

  Future<void> updateUserProfile(UserProfile profile) async {
    await _firestore
        .collection('users')
        .doc(profile.uid)
        .update({
      ...profile.toMap(),
      'fullName': FieldValue.delete(),
      'bio': FieldValue.delete(),
      'availability': FieldValue.delete(),
    });
  }


}
