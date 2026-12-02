import 'package:flutter/material.dart';

import '../../../core/screens/app_shell.dart';
import '../../../core/screens/points_wallet_screen.dart';
import '../../../core/theme/app_colors.dart';
import '../data/home_mock_data.dart';
import '../widgets/home_widgets.dart';
import 'tutor_profile_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _goToTab(BuildContext context, int tab) {
    AppShell.of(context)?.goToTab(tab);
  }

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            HomeHeader(
              points: HomeMockData.pointsBalance,
              onProfileTap: () => _goToTab(context, AppTab.profile),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CampusPointsCard(
                      points: HomeMockData.pointsBalance,
                      pointsPerHour: HomeMockData.pointsPerTeachingHour,
                      levelLabel: HomeMockData.scholarLevel,
                      onWalletTap: () =>
                          _open(context, const PointsWalletScreen()),
                    ),
                    const SizedBox(height: 20),
                    UpcomingSessionSection(
                      session: HomeMockData.upcomingSession,
                      totalCount: HomeMockData.totalSessionsLabel,
                      onSeeAll: () => _goToTab(context, AppTab.sessions),
                      onViewDetails: () => _goToTab(context, AppTab.sessions),
                    ),
                    const SizedBox(height: 20),
                    RecommendedTutorsSection(
                      tutors: HomeMockData.tutors,
                      onExplore: () => _goToTab(context, AppTab.findTutors),
                      // لحد ما نربط Firestore، بروفايل المدرّس الوحيد المتاح
                      // هو الـ Mock (Marcus).
                      onBook: (_) => _open(context, const TutorProfileScreen()),
                    ),
                    const SizedBox(height: 20),
                    BrowseBySkillSection(
                      categories: HomeMockData.skillCategories,
                      onCategoryTap: (_) =>
                          _goToTab(context, AppTab.findTutors),
                    ),
                    const SizedBox(height: 20),
                    OfferHelpBanner(
                      title: HomeMockData.offerTitle,
                      subtitle: HomeMockData.offerSubtitle,
                      onOfferHelp: () => _goToTab(context, AppTab.profile),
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
