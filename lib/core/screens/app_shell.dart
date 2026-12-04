import 'package:flutter/material.dart';

import '../../features/discovery/screens/find_tutors_screen.dart';
import '../../features/discovery/screens/home_screen.dart';
import '../../models/user_profile_model.dart';
import '../../screens/my_profile_screen.dart';
import '../../screens/session_dashboard_page.dart';
import '../theme/app_colors.dart';

/// أرقام التابات في الـ Bottom Navigation.
/// استخدميها بدل الأرقام المباشرة: AppShell.of(context)?.goToTab(AppTab.findTutors)
class AppTab {
  AppTab._();

  static const int home = 0;
  static const int findTutors = 1;
  static const int sessions = 2;
  static const int profile = 3;
}

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    this.profile = UserProfile.sample,
    this.initialTab = AppTab.home,
  });

  final UserProfile profile;
  final int initialTab;

  /// بترجّع الـ Shell اللي فوق الـ context (أو null لو الشاشة مفتوحة برّاه).
  /// بتستخدم لتغيير التاب من أي شاشة جوه الـ Shell.
  static AppShellState? of(BuildContext context) =>
      context.findAncestorStateOfType<AppShellState>();

  @override
  State<AppShell> createState() => AppShellState();
}

class AppShellState extends State<AppShell> {
  late int _currentIndex = widget.initialTab;

  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();

    _screens = [
      const HomeScreen(),
      const FindTutorsScreen(),
      const SessionsDashboardPage(),
      MyProfileScreen(profile: widget.profile),
    ];
  }

  /// بتنقل لتاب معيّن (مثلًا زر Explore في Home بينقل لـ Find Tutors).
  void goToTab(int index) {
    if (index == _currentIndex) return;
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _screens),
      bottomNavigationBar: SafeArea(
        child: Container(
          decoration: const BoxDecoration(
            color: AppColors.background,
            border: Border(top: BorderSide(color: Color(0x14000000))),
          ),
          child: BottomNavigationBar(
            currentIndex: _currentIndex,
            onTap: goToTab,
            type: BottomNavigationBarType.fixed,
            backgroundColor: Colors.transparent,
            elevation: 0,
            selectedItemColor: AppColors.primary,
            unselectedItemColor: AppColors.textSecondary,
            selectedFontSize: 11,
            unselectedFontSize: 11,
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.home_outlined),
                activeIcon: Icon(Icons.home_rounded),
                label: 'Home',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.search_rounded),
                label: 'Find Tutors',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.event_note_outlined),
                label: 'Sessions',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.account_circle_outlined),
                label: 'Profile',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
