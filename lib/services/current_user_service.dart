import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// ملخص بيانات المستخدم الحالي (من users/{uid} في Firestore).
class UserSummary {
  final String uid;
  final String fullName;
  final int pointsBalance;

  const UserSummary({
    required this.uid,
    required this.fullName,
    required this.pointsBalance,
  });

  /// لو مفيش مستخدم مسجّل دخول (أو لسه بيتحمّل).
  static const UserSummary empty = UserSummary(
    uid: '',
    fullName: '',
    pointsBalance: 0,
  );
}

class CurrentUserService {
  CurrentUserService._();

  /// بيتابع المستخدم المسجّل حاليًا ويرجّع بياناته لحظيًا:
  /// أي تغيير في رصيد النقاط بيظهر في كل الشاشات تلقائيًا.
  /// (كل Listener لازم يعمل الـ Stream بتاعه، فاستخدمي CurrentUserBuilder.)
  static Stream<UserSummary> watch() {
    return FirebaseAuth.instance.authStateChanges().asyncExpand((user) {
      if (user == null) return Stream.value(UserSummary.empty);

      return FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .snapshots()
          .map((doc) {
            final data = doc.data();
            if (data == null) {
              return UserSummary(
                uid: user.uid,
                fullName: user.displayName ?? '',
                pointsBalance: 0,
              );
            }
            return UserSummary(
              uid: user.uid,
              fullName: data['fullName'] as String? ?? '',
              pointsBalance: (data['pointsBalance'] as num?)?.toInt() ?? 0,
            );
          });
    });
  }
}
