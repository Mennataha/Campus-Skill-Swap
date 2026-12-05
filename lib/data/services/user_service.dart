import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:skillswap/data/models/user_profile_model.dart';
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
    final isTutor = teachSkills.isNotEmpty;

    await _firestore.collection('users').doc(uid).update({
      'teachSkills': teachSkills,
      'learnSkills': learnSkills,
      'isSetupComplete': true,
      'isTutor': isTutor,
    });

    if (isTutor) {
      await syncTutorProfile(
        uid: uid,
        teachSkills: teachSkills,
      );
    } else {
      await _firestore.collection('tutors').doc(uid).delete();
    }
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
    await syncTutorProfile(
      uid: profile.uid,
      teachSkills: profile.teachSkills,
    );
  }

  Future<void> syncTutorProfile({
    required String uid,
    required List<String> teachSkills,
  }) async {
    final userRef = _firestore.collection('users').doc(uid);
    final tutorRef = _firestore.collection('tutors').doc(uid);

    // No teaching skills means the user should not appear in Find Tutors.
    if (teachSkills.isEmpty) {
      await userRef.update({'isTutor': false});
      await tutorRef.delete();
      return;
    }

    // Read the latest user information from Firestore.
    final userSnapshot = await userRef.get();
    final userData = userSnapshot.data();

    if (!userSnapshot.exists || userData == null) {
      throw Exception('User profile not found.');
    }

    final teachingInfo =
        userData['teachingInfo'] as Map<String, dynamic>? ?? {};

    // Convert the user's availability map into Discovery's expected list.
    final rawAvailability =
        teachingInfo['availability'] as Map<String, dynamic>? ?? {};

    const dayNames = {
      'mon': 'Monday',
      'tue': 'Tuesday',
      'wed': 'Wednesday',
      'thu': 'Thursday',
      'fri': 'Friday',
      'sat': 'Saturday',
      'sun': 'Sunday',
    };

    final availability = <Map<String, dynamic>>[];

    for (final entry in rawAvailability.entries) {
      final day = dayNames[entry.key];
      if (day == null) continue;

      final times = entry.value as List<dynamic>? ?? [];

      for (final time in times) {
        availability.add({
          'day': day,
          'time': time.toString(),
          'iconKey': entry.key == 'sat' || entry.key == 'sun'
              ? 'weekend'
              : 'calendar',
          'isAvailable': true,
        });
      }
    }

    // Discovery expects each skill to be a map, not a plain string.
    final skills = teachSkills.map((skill) {
      return {
        'name': skill,
        'iconKey': 'code',
        'isExpert': false,
      };
    }).toList();

    await userRef.update({'isTutor': true});

    await tutorRef.set({
      'name': userData['name'] ?? '',
      'university': userData['university'] ?? '',
      'major': userData['major'] ?? '',
      'rating': (userData['ratingAverage'] as num?)?.toDouble() ?? 0.0,
      'reviewsCount': (userData['ratingCount'] as num?)?.toInt() ?? 0,
      'pricePerHour':
      (teachingInfo['pricePerHour'] as num?)?.toInt() ?? 0,
      'skills': skills,
      'isVerified': false,
      'isOnline': false,
      'availableThisWeek': availability.isNotEmpty,
      'imageUrl': userData['photoUrl'] ?? '',
      'verifiedLabel': '',
      'hoursTaught': 0,
      'aboutBadge': '',
      'about': teachingInfo['about'] ?? '',
      'timezone': '',
      'responseNote': '',
      'availability': availability,
    }, SetOptions(merge: true));
  }

}
