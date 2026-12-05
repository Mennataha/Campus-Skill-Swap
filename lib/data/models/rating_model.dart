
class RatingModel {
  final String sessionId;
  final String reviewerId;
  final String revieweeId;
  final int rating;
  final List<String> compliments;
  final String? review;

  const RatingModel({
    required this.sessionId,
    required this.reviewerId,
    required this.revieweeId,
    required this.rating,
    required this.compliments,
    this.review,
  });

  Map<String, dynamic> toMap() {
    return {
      'sessionId': sessionId,
      'reviewerId': reviewerId,
      'revieweeId': revieweeId,
      'rating': rating,
      'compliments': compliments,
      'review': review,
    };
  }
}
