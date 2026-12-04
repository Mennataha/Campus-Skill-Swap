
import 'package:cloud_firestore/cloud_firestore.dart';

class PointsService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // 1. Listen to user's points balance
  Stream<int> watchPointsBalance(String uid) {
    return _firestore
        .collection('users')
        .doc(uid)
        .snapshots()
        .map((snapshot) {
      if (!snapshot.exists) {
        throw StateError('User profile does not exist');
      }

      final balance = snapshot.data()?['pointsBalance'];

      return balance is num ? balance.toInt() : 0;
    });
  }

  // 2. Listen to user's points transactions
  Stream<List<Map<String, dynamic>>> watchTransactions(String uid) {
    return _firestore
        .collection('pointsTransactions')
        .where('userId', isEqualTo: uid)
        .orderBy('date', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return {
          'id': doc.id,
          ...doc.data(),
        };
      }).toList();
    });
  }

  // 3. Add points
  Future<void> earnPoints({
    required String uid,
    required int amount,
    String? sessionId,
  }) async {
    await _updatePoints(
      uid: uid,
      amount: amount,
      type: 'earned',
      sessionId: sessionId,
    );
  }

  // 4. Spend points
  Future<void> spendPoints({
    required String uid,
    required int amount,
    String? sessionId,
  }) async {
    await _updatePoints(
      uid: uid,
      amount: amount,
      type: 'spent',
      sessionId: sessionId,
    );
  }

  // 5. Update balance and save transaction atomically
  Future<void> _updatePoints({
    required String uid,
    required int amount,
    required String type,
    String? sessionId,
  }) async {
    if (amount <= 0) {
      throw ArgumentError('Amount must be greater than zero');
    }

    final userRef = _firestore.collection('users').doc(uid);

    final transactionRef =
        _firestore.collection('pointsTransactions').doc();

    await _firestore.runTransaction((transaction) async {
      final userSnapshot = await transaction.get(userRef);

      if (!userSnapshot.exists) {
        throw StateError('User profile does not exist');
      }

      final data = userSnapshot.data()!;
      final currentBalance =
          (data['pointsBalance'] as num?)?.toInt() ?? 0;

      final newBalance = type == 'earned'
          ? currentBalance + amount
          : currentBalance - amount;

      if (newBalance < 0) {
        throw StateError('Insufficient points balance');
      }

      transaction.update(userRef, {
        'pointsBalance': newBalance,
      });

      transaction.set(transactionRef, {
        'userId': uid,
        'amount': amount,
        'type': type,
        'date': FieldValue.serverTimestamp(),
        if (sessionId != null) 'sessionId': sessionId,
      });
    });
  }
}
