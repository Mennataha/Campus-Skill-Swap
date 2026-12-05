import 'package:flutter/material.dart';

import '../../../core/navigation/app_shell.dart';
import '../../points/screens/points_wallet_screen.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/current_user_builder.dart';
import '../../../data//datasources/find_tutors_mock_data.dart';
import '../../../data/datasources/home_mock_data.dart';
import '../../../data/repositories/tutors_repository.dart';
import '../widgets/home_widgets.dart';
import 'tutor_profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<TutorListItem> _items = const [];
  List<Tutor> _recommended = const [];
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _loadRecommended();
  }

  /// Recommended Tutors بتيجي من الـ Repository (أعلى 3 تقييمًا).
  /// باقي الـ Home (النقاط والجلسة والتصنيفات) لسه Mock لأنها مسؤولية
  /// أجزاء تانية (Points / Sessions).
  Future<void> _loadRecommended() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final items = List<TutorListItem>.of(await tutorsRepository.getTutors())
        ..sort((a, b) => b.rating.compareTo(a.rating));
      final top = items.take(3).toList();
      if (!mounted) return;
      setState(() {
        _items = top;
        _recommended = top.map(_toHomeTutor).toList();
        _loading = false;
      });
    } catch (e) {
      debugPrint('Failed to load recommended tutors: $e');
      if (!mounted) return;
      setState(() {
        _failed = true;
        _loading = false;
      });
    }
  }

  Tutor _toHomeTutor(TutorListItem t) {
    return Tutor(
      name: t.name,
      major: t.major,
      skill: t.skills.take(2).join(' & '),
      rating: t.rating,
      reviewsCount: t.reviewsCount,
      pricePerHour: t.pricePerHour,
      imageUrl: t.imageUrl,
    );
  }

  void _goToTab(int tab) {
    AppShell.of(context)?.goToTab(tab);
  }

  void _open(Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  void _bookTutor(Tutor tutor) {
    final matches = _items.where((i) => i.name == tutor.name);
    if (matches.isEmpty) return;
    _open(TutorProfileScreen(tutorId: matches.first.id));
  }

  Widget _buildRecommended() {
    if (_loading || _failed || _recommended.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(title: 'Recommended Tutors'),
          const SizedBox(height: 10),
          SizedBox(
            height: 120,
            child: Center(
              child: _loading
                  ? const CircularProgressIndicator(color: AppColors.primary)
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _failed
                              ? 'Couldn’t load tutors.'
                              : 'No tutors available yet.',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        if (_failed)
                          TextButton(
                            onPressed: _loadRecommended,
                            child: const Text('Try again'),
                          ),
                      ],
                    ),
            ),
          ),
        ],
      );
    }
    return RecommendedTutorsSection(
      tutors: _recommended,
      onExplore: () => _goToTab(AppTab.findTutors),
      onBook: _bookTutor,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            CurrentUserBuilder(
              builder: (context, user) => HomeHeader(
                points: user.pointsBalance,
                onProfileTap: () => _goToTab(AppTab.profile),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CurrentUserBuilder(
                      builder: (context, user) => CampusPointsCard(
                        points: user.pointsBalance,
                        pointsPerHour: HomeMockData.pointsPerTeachingHour,
                        levelLabel: HomeMockData.scholarLevel,
                        onWalletTap: () => _open(const PointsWalletScreen()),
                      ),
                    ),
                    const SizedBox(height: 20),
                    UpcomingSessionSection(
                      session: HomeMockData.upcomingSession,
                      totalCount: HomeMockData.totalSessionsLabel,
                      onSeeAll: () => _goToTab(AppTab.sessions),
                      onViewDetails: () => _goToTab(AppTab.sessions),
                    ),
                    const SizedBox(height: 20),
                    _buildRecommended(),
                    const SizedBox(height: 20),
                    BrowseBySkillSection(
                      categories: HomeMockData.skillCategories,
                      onCategoryTap: (_) => _goToTab(AppTab.findTutors),
                    ),
                    const SizedBox(height: 20),
                    OfferHelpBanner(
                      title: HomeMockData.offerTitle,
                      subtitle: HomeMockData.offerSubtitle,
                      onOfferHelp: () => _goToTab(AppTab.profile),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
