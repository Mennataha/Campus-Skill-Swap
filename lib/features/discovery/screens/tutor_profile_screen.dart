import 'package:flutter/material.dart';
import 'package:skillswap/screens/request_session_page.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/current_user_builder.dart';
import '../data/tutor_profile_mock_data.dart';
import '../data/tutors_repository.dart';
import '../widgets/tutor_profile_widgets.dart';
import '../widgets/tutors_error_state.dart';

class TutorProfileScreen extends StatefulWidget {
  /// الـ ID بتاع المدرّس (Document ID في Collection `tutors`).
  /// الافتراضي marcus-vance علشان تقدري تجربي الشاشة لوحدها.
  final String tutorId;

  const TutorProfileScreen({super.key, this.tutorId = 'marcus-vance'});

  @override
  State<TutorProfileScreen> createState() => _TutorProfileScreenState();
}

class _TutorProfileScreenState extends State<TutorProfileScreen> {
  TutorProfileData? _tutor;
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final tutor = await tutorsRepository.getTutorProfile(widget.tutorId);
      if (!mounted) return;
      setState(() {
        _tutor = tutor;
        _loading = false;
      });
    } catch (e) {
      debugPrint('Failed to load tutor profile: $e');
      if (!mounted) return;
      setState(() {
        _failed = true;
        _loading = false;
      });
    }
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }
    if (_failed) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: TutorsErrorState(
          title: 'Couldn’t load this profile',
          onRetry: _loadProfile,
        ),
      );
    }
    final tutor = _tutor;
    if (tutor == null) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: TutorsErrorState(
          title: 'Tutor not found',
          message: 'This tutor profile is no longer available.',
          onRetry: _loadProfile,
        ),
      );
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        children: [
          ProfileHeroCard(tutor: tutor),
          const SizedBox(height: 16),
          AboutSection(tutor: tutor),
          const SizedBox(height: 16),
          SkillsSection(skills: tutor.skills),
          const SizedBox(height: 16),
          AvailabilitySection(tutor: tutor),
          const SizedBox(height: 16),
          ReviewsSection(tutor: tutor),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tutor = _tutor;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const TutorProfileHeader(),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
      bottomNavigationBar: tutor == null
          ? null
          : SafeArea(
              child: CurrentUserBuilder(
                builder: (context, user) => RequestSessionBar(
                  pricePerHour: tutor.pricePerHour,
                  balance: user.pointsBalance,
                  onRequest: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const RequestSessionPage(tutorId: '',),
                      ),
                    );
                  },
                ),
              ),
            ),
    );
  }
}
