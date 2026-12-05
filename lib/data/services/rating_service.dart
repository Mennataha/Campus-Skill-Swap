
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:skillswap/data/models/rating_model.dart';

class RatingService {
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  // Submit a session rating
  Future<void> submitRating(RatingModel rating) async {
    // Validate rating
    if (rating.rating < 1 || rating.rating > 5) {
      throw ArgumentError('Rating must be between 1 and 5');
    }

    if (rating.sessionId.trim().isEmpty) {
      throw ArgumentError('Session ID is required');
    }

    if (rating.reviewerId.trim().isEmpty ||
        rating.revieweeId.trim().isEmpty) {
      throw ArgumentError('Reviewer and reviewee IDs are required');
    }

    // Create a unique document ID for this review
    final reviewId =
        '${rating.sessionId}_${rating.reviewerId}';

    final reviewRef =
        _firestore.collection('reviews').doc(reviewId);

    // Save review only once per reviewer per session
    await _firestore.runTransaction((transaction) async {
      final existingReview = await transaction.get(reviewRef);

      if (existingReview.exists) {
        throw StateError(
          'You have already submitted a review for this session',
        );
      }

      transaction.set(reviewRef, {
        ...rating.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
