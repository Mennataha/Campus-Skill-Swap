
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../data/models/rating_model.dart';
import '../../../data/services/rating_service.dart';

class RateSessionScreen extends StatefulWidget {
  final String? sessionId;
  final String? revieweeId;

  const RateSessionScreen({
    super.key,
    this.sessionId,
    this.revieweeId,
  });

  @override
  State<RateSessionScreen> createState() => _RateSessionScreenState();
}

class _RateSessionScreenState extends State<RateSessionScreen> {
  int selectedRating = 0;

  final Set<String> selectedCompliments = {};

  final TextEditingController reviewController =
      TextEditingController();

  final List<String> compliments = [
    'Patient explainer',
    'Deep topic mastery',
    'Punctual & prepared',
    'Solved homework blockers',
    'Great practice problems',
  ];

  final RatingService _ratingService = RatingService();

  bool isSubmitted = false;
  bool isSubmitting = false;

  @override
  void dispose() {
    reviewController.dispose();
    super.dispose();
  }

  String get ratingMessage {
    switch (selectedRating) {
      case 1:
        return 'Poor session';
      case 2:
        return 'Could be better';
      case 3:
        return 'Good session';
      case 4:
        return 'Great session!';
      case 5:
        return 'Excellent session!';
      default:
        return 'Tap a star to rate';
    }
  }

  // Submit rating to Firebase
  Future<void> submitRating() async {
    if (selectedRating == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a rating first'),
        ),
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please sign in first'),
        ),
      );
      return;
    }

    if (widget.sessionId == null ||
        widget.revieweeId == null ||
        widget.sessionId!.trim().isEmpty ||
        widget.revieweeId!.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Session details are not available yet',
          ),
        ),
      );
      return;
    }

    setState(() {
      isSubmitting = true;
    });

    try {
      final rating = RatingModel(
        sessionId: widget.sessionId!,
        reviewerId: user.uid,
        revieweeId: widget.revieweeId!,
        rating: selectedRating,
        compliments: selectedCompliments.toList(),
        review: reviewController.text.trim().isEmpty
            ? null
            : reviewController.text.trim(),
      );

      await _ratingService.submitRating(rating);

      if (!mounted) return;

      setState(() {
        isSubmitted = true;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to submit rating: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF087C70);
    const backgroundColor = Color(0xFFF7FAFC);
    const textColor = Color(0xFF24343B);
    const secondaryColor = Color(0xFF718096);

    return Scaffold(
      backgroundColor: backgroundColor,

      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Rate Session',
          style: TextStyle(
            color: textColor,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.more_horiz),
            onPressed: () {},
          ),
          const Padding(
            padding: EdgeInsets.only(right: 16),
            child: CircleAvatar(
              radius: 17,
              backgroundColor: Color(0xFFEAF5F3),
              child: Icon(
                Icons.person,
                color: primaryColor,
              ),
            ),
          ),
        ],
      ),

      body: SafeArea(
        child: isSubmitted
            ? _buildSuccessScreen(primaryColor, textColor)
            : _buildRatingForm(
                primaryColor,
                textColor,
                secondaryColor,
              ),
      ),
    );
  }

  Widget _buildRatingForm(
    Color primaryColor,
    Color textColor,
    Color secondaryColor,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Session Completed
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFEAF5F3),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.check_circle,
                  color: Color(0xFF087C70),
                  size: 17,
                ),
                SizedBox(width: 7),
                Text(
                  'Session Completed',
                  style: TextStyle(
                    color: Color(0xFF087C70),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          const Text(
            'How was your session?',
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
              color: Color(0xFF24343B),
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Your feedback helps build a better learning community.',
            style: TextStyle(
              fontSize: 14,
              color: Color(0xFF718096),
            ),
          ),

          const SizedBox(height: 24),

          // Tutor information
          _buildTutorCard(),

          const SizedBox(height: 24),

          // Rating
          _buildSectionTitle('Overall Rating'),

          const SizedBox(height: 12),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: _cardDecoration(),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) {
                    final rating = index + 1;

                    return IconButton(
                      onPressed: () {
                        setState(() {
                          selectedRating = rating;
                        });
                      },
                      icon: Icon(
                        rating <= selectedRating
                            ? Icons.star
                            : Icons.star_border,
                        color: const Color(0xFFF5B64C),
                        size: 38,
                      ),
                    );
                  }),
                ),

                const SizedBox(height: 8),

                Text(
                  ratingMessage,
                  style: const TextStyle(
                    color: Color(0xFF087C70),
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Compliments
          _buildSectionTitle('Quick Compliments'),

          const SizedBox(height: 6),

          const Text(
            'What did your tutor do well?',
            style: TextStyle(
              color: Color(0xFF718096),
              fontSize: 13,
            ),
          ),

          const SizedBox(height: 14),

          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: compliments.map((compliment) {
              final isSelected =
                  selectedCompliments.contains(compliment);

              return FilterChip(
                label: Text(compliment),
                selected: isSelected,
                onSelected: (selected) {
                  setState(() {
                    if (selected) {
                      selectedCompliments.add(compliment);
                    } else {
                      selectedCompliments.remove(compliment);
                    }
                  });
                },
                selectedColor: const Color(0xFFD7F1EB),
                checkmarkColor: primaryColor,
                backgroundColor: Colors.white,
                side: BorderSide(
                  color: isSelected
                      ? primaryColor
                      : const Color(0xFFE2E8F0),
                ),
                labelStyle: TextStyle(
                  color: isSelected
                      ? primaryColor
                      : textColor,
                  fontSize: 12,
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 24),

          // Public review
          _buildSectionTitle('Public Review (Optional)'),

          const SizedBox(height: 12),

          Container(
            decoration: _cardDecoration(),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                TextField(
                  controller: reviewController,
                  maxLines: 4,
                  maxLength: 300,
                  onChanged: (_) {
                    setState(() {});
                  },
                  decoration: const InputDecoration(
                    hintText: 'Share your experience...',
                    border: InputBorder.none,
                    counterText: '',
                  ),
                ),

                Text(
                  '${reviewController.text.length}/300',
                  style: const TextStyle(
                    color: Color(0xFF718096),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.lock_outline,
                color: Color(0xFF718096),
                size: 16,
              ),
              SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Your review will be visible to other students.',
                  style: TextStyle(
                    color: Color(0xFF718096),
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 22),

          // Points information
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF3D9),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.info_outline,
                  color: Color(0xFFB7791F),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Points transfer will be connected after session details are finalized.',
                    style: TextStyle(
                      color: Color(0xFF805B19),
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),

          // Submit button
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: isSubmitting ? null : submitRating,
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: isSubmitting
                  ? const CircularProgressIndicator(
                      color: Colors.white,
                    )
                  : const Text(
                      'Submit Rating',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
            ),
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildTutorCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 28,
            backgroundColor: Color(0xFFEAF5F3),
            child: Icon(
              Icons.person,
              color: Color(0xFF087C70),
              size: 30,
            ),
          ),

          const SizedBox(width: 14),

          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Maya Lin',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Color(0xFF24343B),
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Calculus I Session',
                  style: TextStyle(
                    color: Color(0xFF718096),
                    fontSize: 13,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Oct 24 • 1 hour taught',
                  style: TextStyle(
                    color: Color(0xFF718096),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),

          const Text(
            'Tutor',
            style: TextStyle(
              color: Color(0xFF087C70),
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessScreen(
    Color primaryColor,
    Color textColor,
  ) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: _cardDecoration(),
          child: Column(
            children: [
              const CircleAvatar(
                radius: 38,
                backgroundColor: Color(0xFFEAF5F3),
                child: Icon(
                  Icons.check_circle,
                  color: Color(0xFF087C70),
                  size: 48,
                ),
              ),

              const SizedBox(height: 20),

              const Text(
                'Rating Submitted!',
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF24343B),
                ),
              ),

              const SizedBox(height: 12),

              const Text(
                'Your review has been successfully saved.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFF718096),
                  fontSize: 14,
                ),
              ),

              const SizedBox(height: 20),

              Text(
                'You gave $selectedRating.0 stars',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                  color: Color(0xFF24343B),
                ),
              ),

              const SizedBox(height: 20),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3D9),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Column(
                  children: [
                    Text(
                      'Points',
                      style: TextStyle(
                        color: Color(0xFF805B19),
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Coming soon',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFB7791F),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.verified,
                    color: Color(0xFF087C70),
                    size: 19,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Peer Endorsement Recorded',
                    style: TextStyle(
                      color: Color(0xFF087C70),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Return to Dashboard'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.bold,
        color: Color(0xFF24343B),
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: const Color(0xFFE2E8F0),
      ),
    );
  }
}
