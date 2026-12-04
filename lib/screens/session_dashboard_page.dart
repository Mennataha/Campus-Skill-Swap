import 'dart:ui' show ImageFilter;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'session_detailes_page.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';

// -----------------------------------------------------------------------------
// Design tokens that are not part of AppColors (kept local to this page).
// The "container" tints are derived from your own palette.
// -----------------------------------------------------------------------------
const Color _textMuted = Color(0xFF3D4947); // on-surface-variant
const Color _accentDark = Color(0xFF825100); // tertiary
const Color _accentFixed = Color(0xFFFFDDB8); // tertiary-fixed
const Color _onAccentFixed = Color(0xFF2A1700); // on-tertiary-fixed
const Color _onAccentFixedVariant = Color(0xFF653E00);

final Color _surfaceContainer = Color.alphaBlend(
  AppColors.primary.withValues(alpha: 0.06),
  AppColors.surfaceLight,
);

// Text styles built on top of AppTextStyles (size / weight / line-height from the design)
final TextStyle _headlineMd =
    AppTextStyles.heading3.copyWith(fontSize: 20, height: 28 / 20);
final TextStyle _titleMd =
    AppTextStyles.heading3.copyWith(fontSize: 16, height: 24 / 16);
final TextStyle _bodyMd = AppTextStyles.bodyMedium.copyWith(height: 20 / 14);
final TextStyle _labelLg =
    AppTextStyles.label.copyWith(fontSize: 14, height: 20 / 14);
final TextStyle _labelMd = AppTextStyles.label
    .copyWith(fontSize: 12, fontWeight: FontWeight.w500, height: 16 / 12);
final TextStyle _labelSm = AppTextStyles.caption
    .copyWith(fontSize: 11, fontWeight: FontWeight.w500, height: 14 / 11);

const double _headerHeight = 64;
const double _navHeight = 64;
const double _gutter = 16;

// Tailwind shadow-sm
const List<BoxShadow> _shadowSm = [
  BoxShadow(color: Color(0x0D000000), offset: Offset(0, 1), blurRadius: 2),
];

// =============================================================================
// FIREBASE: model + repository
// -----------------------------------------------------------------------------
// Firestore structure
//
// sessions/{sessionId}
//   participantIds : [uid1, uid2]
//   learnerId      : string   (uid of the learner)
//   tutorId        : string   (uid of the tutor)
//   otherName      : string   (name of the other person, shown on the card)
//   subject        : string   e.g. "Calculus I • Derivatives & Integrals"
//   imageUrl       : string
//   status         : "accepted" | "pending" | "completed"
//   points         : number
//   start, end     : timestamp
//   requestedAt    : timestamp (optional, used for "Requested 2h ago")
//   meetLink       : string   (optional)
//   location       : string   (optional)
//
// users/{uid}
//   points : number
// =============================================================================

enum SessionStatus { accepted, pending, completed }

class SessionModel {
  final String id;
  final String otherName;
  final String subject;
  final String imageUrl;
  final SessionStatus status;
  final bool isLearning; // true = you are learning, false = you are teaching
  final int points;
  final DateTime start;
  final DateTime end;
  final DateTime? requestedAt;
  final String? meetLink;
  final String? location;

  const SessionModel({
    required this.id,
    required this.otherName,
    required this.subject,
    required this.imageUrl,
    required this.status,
    required this.isLearning,
    required this.points,
    required this.start,
    required this.end,
    this.requestedAt,
    this.meetLink,
    this.location,
  });

  bool get isPending => status == SessionStatus.pending;

  bool get isPast =>
      status == SessionStatus.completed ||
      (status == SessionStatus.accepted && end.isBefore(DateTime.now()));

  bool get isUpcoming => status == SessionStatus.accepted && !isPast;

  factory SessionModel.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
    String myUid,
  ) {
    final d = doc.data() ?? <String, dynamic>{};
    final start = (d['start'] as Timestamp?)?.toDate() ?? DateTime.now();
    final end = (d['end'] as Timestamp?)?.toDate() ??
        start.add(const Duration(hours: 1));

    return SessionModel(
      id: doc.id,
      otherName: (d['otherName'] ?? '') as String,
      subject: (d['subject'] ?? '') as String,
      imageUrl: (d['imageUrl'] ?? '') as String,
      status: SessionStatus.values.firstWhere(
        (s) => s.name == d['status'],
        orElse: () => SessionStatus.pending,
      ),
      isLearning: d['learnerId'] == myUid,
      points: (d['points'] as num?)?.toInt() ?? 0,
      start: start,
      end: end,
      requestedAt: (d['requestedAt'] as Timestamp?)?.toDate(),
      meetLink: (d['meetLink'] as String?)?.isEmpty ?? true
          ? null
          : d['meetLink'] as String?,
      location: d['location'] as String?,
    );
  }
}

class SessionsRepository {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  /// All sessions the current user takes part in (sorted by start date).
  /// Sorting is done on the client, so no composite index is required.
  Stream<List<SessionModel>> watchSessions() {
    final uid = _uid;
    if (uid == null) return Stream.value(const <SessionModel>[]);

    return _db
        .collection('sessions')
        .where('participantIds', arrayContains: uid)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map((d) => SessionModel.fromDoc(d, uid)).toList()
        ..sort((a, b) => a.start.compareTo(b.start));
      return list;
    });
  }

  /// Live swap points of the current user.
  Stream<int> watchPoints() {
    final uid = _uid;
    if (uid == null) return Stream.value(0);

    return _db
        .collection('users')
        .doc(uid)
        .snapshots()
        .map((d) => (d.data()?['points'] as num?)?.toInt() ?? 0);
  }

  Future<void> cancelRequest(String sessionId) =>
      _db.collection('sessions').doc(sessionId).delete();
}

// =============================================================================
// Helpers
// =============================================================================

Future<void> _openLink(BuildContext context, String? link) async {
  if (link == null || link.isEmpty) return;
  final uri = Uri.tryParse(link);
  if (uri == null) return;
  final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Could not open the link')));
  }
}

String _dayLabel(DateTime d) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  final diff = day.difference(today).inDays;
  final md = DateFormat('MMM d').format(d);
  if (diff == 0) return 'Today, $md';
  if (diff == 1) return 'Tomorrow, $md';
  return '${DateFormat('EEEE').format(d)}, $md';
}

/// "Tomorrow, Oct 24 • 3:30 PM - 4:30 PM"
String _formatRange(DateTime start, DateTime end) {
  final t = DateFormat('h:mm a');
  return '${_dayLabel(start)} • ${t.format(start)} - ${t.format(end)}';
}

/// "Saturday, Oct 26 • 11:00 AM"
String _formatStart(DateTime start) =>
    '${_dayLabel(start)} • ${DateFormat('h:mm a').format(start)}';

String _startsIn(DateTime start) {
  final diff = start.difference(DateTime.now());
  if (diff.isNegative) return 'Happening now';
  if (diff.inMinutes < 60) {
    final m = diff.inMinutes <= 0 ? 1 : diff.inMinutes;
    return 'Starts in $m min';
  }
  if (diff.inHours < 48) return 'Starts in ${diff.inHours} hours';
  return 'Starts in ${diff.inDays} days';
}

String _timeAgo(DateTime d) {
  final diff = DateTime.now().difference(d);
  if (diff.inMinutes < 1) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  return '${diff.inDays}d ago';
}

enum _SessionTab { upcoming, pending, past }

class SessionsDashboardPage extends StatefulWidget {
  const SessionsDashboardPage({super.key});

  @override
  State<SessionsDashboardPage> createState() => _SessionsDashboardPageState();
}

class _SessionsDashboardPageState extends State<SessionsDashboardPage> {
  final SessionsRepository _repo = SessionsRepository();
  late final Stream<List<SessionModel>> _sessionsStream = _repo.watchSessions();
  late final Stream<int> _pointsStream = _repo.watchPoints();

  _SessionTab _tab = _SessionTab.upcoming;

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          Positioned.fill(
            child: SingleChildScrollView(
              padding: EdgeInsets.only(
                top: padding.top + _headerHeight,
                bottom: 96 + padding.bottom,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: _gutter),
                    child: StreamBuilder<List<SessionModel>>(
                      stream: _sessionsStream,
                      builder: (context, snap) {
                        if (snap.connectionState == ConnectionState.waiting) {
                          return const Padding(
                            padding: EdgeInsets.all(48),
                            child: Center(child: CircularProgressIndicator()),
                          );
                        }
                        if (snap.hasError) {
                          return Padding(
                            padding: const EdgeInsets.all(32),
                            child: Center(
                              child: Text(
                                'Something went wrong while loading your sessions.',
                                textAlign: TextAlign.center,
                                style: _bodyMd.copyWith(color: _textMuted),
                              ),
                            ),
                          );
                        }

                        final all = snap.data ?? const <SessionModel>[];
                        final upcoming =
                            all.where((s) => s.isUpcoming).toList();
                        final pending = all.where((s) => s.isPending).toList();
                        final past = all.where((s) => s.isPast).toList()
                          ..sort((a, b) => b.start.compareTo(a.start));

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: 16,
                          children: [
                            _buildTabs(upcoming.length, pending.length),
                            if (_tab == _SessionTab.upcoming)
                              _buildUpcoming(upcoming),
                            if (_tab == _SessionTab.pending)
                              _buildPending(pending),
                            if (_tab == _SessionTab.past) _buildPast(past),
                            _buildPlayground(),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: _Header(pointsStream: _pointsStream)),
          const Positioned(bottom: 0, left: 0, right: 0, child: _BottomNav()),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Segmented tabs
  // ---------------------------------------------------------------------------
  Widget _buildTabs(int upcomingCount, int pendingCount) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _surfaceContainer,
        borderRadius: BorderRadius.circular(12),
        boxShadow: _shadowSm,
      ),
      child: Row(
        children: [
          Expanded(
            child: _TabButton(
              label: 'Upcoming',
              badge: upcomingCount > 0 ? '$upcomingCount' : null,
              badgeColor: AppColors.primary,
              badgeTextColor: Colors.white,
              selected: _tab == _SessionTab.upcoming,
              onTap: () => setState(() => _tab = _SessionTab.upcoming),
            ),
          ),
          Expanded(
            child: _TabButton(
              label: 'Pending',
              badge: pendingCount > 0 ? '$pendingCount' : null,
              badgeColor: _accentFixed,
              badgeTextColor: _onAccentFixed,
              selected: _tab == _SessionTab.pending,
              onTap: () => setState(() => _tab = _SessionTab.pending),
            ),
          ),
          Expanded(
            child: _TabButton(
              label: 'Past',
              selected: _tab == _SessionTab.past,
              onTap: () => setState(() => _tab = _SessionTab.past),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Upcoming view
  // ---------------------------------------------------------------------------
  Widget _buildUpcoming(List<SessionModel> list) {
    if (list.isEmpty) {
      return _buildEmptyState(
        title: 'No upcoming sessions',
        message:
            'Book a session with one of your campus peers and it will show up right here.',
      );
    }

    // The next session that already has a meeting link.
    final withLink = list.where((s) => s.meetLink != null);
    final next = withLink.isEmpty ? null : withLink.first;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        if (next != null) _buildNextSessionBanner(next),
        ...list.map(_buildSessionCard),
      ],
    );
  }

  /// Next session alert spotlight
  Widget _buildNextSessionBanner(SessionModel s) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primaryLight.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(12),
        boxShadow: _shadowSm,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                    boxShadow: _shadowSm,
                  ),
                  child: const Icon(Icons.videocam_outlined,
                      size: 20, color: Colors.white),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Your ${s.subject.split(' • ').first} meetup is ready',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _labelMd.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                      Text(
                        '${_startsIn(s.start)} • Link generated',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _bodyMd.copyWith(color: _textMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _PressScale(
            scale: 0.95,
            child: _InkBox(
              color: AppColors.primary,
              radius: BorderRadius.circular(9999),
              shadows: _shadowSm,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              onTap: () => _openLink(context, s.meetLink),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Join', style: _labelMd.copyWith(color: Colors.white)),
                  const SizedBox(width: 4),
                  const Icon(Icons.open_in_new, size: 14, color: Colors.white),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Pending view
  // ---------------------------------------------------------------------------
  Widget _buildPending(List<SessionModel> list) {
    if (list.isEmpty) {
      return _buildEmptyState(
        title: 'No pending requests',
        message:
            'Requests you send to tutors will wait here until they are confirmed.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: list.map(_buildSessionCard).toList(),
    );
  }

  // ---------------------------------------------------------------------------
  // Past view (list or empty state)
  // ---------------------------------------------------------------------------
  Widget _buildPast(List<SessionModel> list) {
    if (list.isEmpty) {
      return _buildEmptyState(
        title: 'No past sessions yet',
        message:
            'Once you complete study sessions with your campus peers, your session notes and reviews will appear right here.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: list.map(_buildSessionCard).toList(),
    );
  }

  Widget _buildEmptyState({required String title, required String message}) {
    return _SurfaceCard(
      padding: 32,
      child: Column(
        spacing: 8,
        children: [
          Container(
            width: 80,
            height: 80,
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: _surfaceContainer,
              shape: BoxShape.circle,
              boxShadow: _shadowSm,
            ),
            child: const Icon(Icons.history_edu_outlined,
                size: 40, color: AppColors.primary),
          ),
          Text(title, style: _headlineMd, textAlign: TextAlign.center),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: _bodyMd.copyWith(color: _textMuted),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: _PressScale(
                scale: 0.95,
                child: _InkBox(
                  color: AppColors.primary,
                  radius: BorderRadius.circular(12),
                  shadows: _shadowSm,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  // TODO: navigate to Find Tutors.
                  onTap: () {},
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.search, size: 20, color: Colors.white),
                      const SizedBox(width: 8),
                      Text('Find a Tutor',
                          style: _labelLg.copyWith(color: Colors.white)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // One session card built from Firestore data (same widgets as before)
  // ---------------------------------------------------------------------------
  
Widget _buildSessionCard(SessionModel s) {
  final isPending = s.isPending;
  final isPast = s.isPast;

  void openDetails() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SessionDetailsPage(sessionId: s.id),
      ),
    );
  }

  final Widget statusPill = isPending
      ? const _Pill(
          color: _accentFixed,
          textColor: _onAccentFixed,
          icon: Icons.hourglass_top_outlined,
          iconSize: 14,
          text: 'Pending',
          semibold: true,
          gap: 4,
        )
      : _Pill(
          color: AppColors.primaryLight,
          textColor: AppColors.primary,
          icon: isPast
              ? Icons.task_alt_outlined
              : Icons.check_circle_outline,
          iconSize: 14,
          text: isPast ? 'Completed' : 'Accepted',
          semibold: true,
          gap: 4,
        );

  final List<Widget> badges = [
    _Pill(
      color: s.isLearning
          ? AppColors.surfaceLight
          : _surfaceContainer,
      textColor: AppColors.primary,
      icon: s.isLearning
          ? Icons.school_outlined
          : Icons.co_present_outlined,
      iconSize: 16,
      text: s.isLearning ? 'You are learning' : 'You are teaching',
      gap: 6,
    ),
    if (isPending && s.requestedAt != null)
      _Pill(
        color: _surfaceContainer,
        textColor: _textMuted,
        icon: Icons.schedule_outlined,
        iconSize: 14,
        text: 'Requested ${_timeAgo(s.requestedAt!)}',
        gap: 4,
      )
    else
      _Pill(
        color: _accentFixed,
        textColor: _onAccentFixed,
        icon: s.isLearning
            ? Icons.token_outlined
            : Icons.add_circle_outline,
        iconColor: _accentDark,
        iconSize: 14,
        text: s.isLearning
            ? '${s.points} Swap Pts'
            : 'Earn +${s.points} Pts',
        gap: 4,
      ),
  ];

  final Widget infoBlock = _InfoBlock(
    color: isPending ? _surfaceContainer : AppColors.surfaceLight,
    rows: [
      _InfoRow(
        icon: Icons.calendar_today_outlined,
        iconColor: AppColors.primary,
        text: _formatStart(s.start),
        primary: true,
      ),
      _InfoRow(
        icon: Icons.access_time_outlined,
        iconColor: _textMuted,
        text:
            '${DateFormat('h:mm a').format(s.start)} - ${DateFormat('h:mm a').format(s.end)}',
      ),
      if (s.location != null && s.location!.isNotEmpty)
        _InfoRow(
          icon: Icons.location_on_outlined,
          iconColor: _textMuted,
          text: s.location!,
        ),
    ],
  );

  final Widget actions;

  if (isPending) {
    if (s.isLearning) {
      actions = Row(
        spacing: 8,
        children: [
          Expanded(
            child: _CardButton(
              label: 'Cancel Request',
              color: _surfaceContainer,
              textColor: AppColors.textPrimary,
              small: true,
              onTap: () => _confirmCancel(s),
            ),
          ),
          Expanded(
            child: _CardButton(
              label: 'View Request',
              color: AppColors.primary,
              textColor: Colors.white,
              small: true,
              onTap: openDetails,
            ),
          ),
        ],
      );
    } else {
      actions = _CardButton(
        label: 'View Request',
        color: AppColors.primary,
        textColor: Colors.white,
        onTap: openDetails,
      );
    }
  } else if (isPast) {
    actions = _CardButton(
      label: 'View Details',
      color: _surfaceContainer,
      textColor: AppColors.textPrimary,
      onTap: openDetails,
    );
  } else if (s.meetLink != null) {
    actions = Row(
      spacing: 8,
      children: [
        Expanded(
          child: _CardButton(
            label: 'View Details',
            color: _surfaceContainer,
            textColor: AppColors.textPrimary,
            small: true,
            onTap: openDetails,
          ),
        ),
        Expanded(
          child: _CardButton(
            label: 'Join Meet',
            icon: Icons.video_call_outlined,
            color: AppColors.primary,
            textColor: Colors.white,
            onTap: () => _openLink(context, s.meetLink),
          ),
        ),
      ],
    );
  } else {
    actions = _CardButton(
      label: 'View Session & Prep Notes',
      trailingIcon: Icons.arrow_forward,
      color: _surfaceContainer,
      textColor: AppColors.textPrimary,
      horizontalPadding: 16,
      onTap: openDetails,
    );
  }

  return _SessionCard(
    name: s.otherName,
    subtitle: s.subject,
    imageUrl: s.imageUrl,
    dotColor: isPending ? AppColors.accent : AppColors.primary,
    statusPill: statusPill,
    badges: badges,
    infoBlock: infoBlock,
    actions: actions,
  );
}


  Future<void> _confirmCancel(SessionModel s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel request?'),
        content: Text('Your request to ${s.otherName} will be removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Cancel Request'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _repo.cancelRequest(s.id);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not cancel the request')),
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Empty tab playground
  // ---------------------------------------------------------------------------
  Widget _buildPlayground() {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 2),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(12),
          boxShadow: _shadowSm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.preview_outlined,
                          size: 20, color: AppColors.primary),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text('Empty Tab Playground',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _labelLg),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: _surfaceContainer,
                    borderRadius: BorderRadius.circular(9999),
                  ),
                  child: Text('Interactive Preview',
                      style: _labelSm.copyWith(color: _textMuted)),
                ),
              ],
            ),
            Text(
              'Switch tabs above to test full dashboard cards or preview empty state messaging for zero-state scenarios.',
              style: _bodyMd.copyWith(color: _textMuted),
            ),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                boxShadow: _shadowSm,
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                      color: AppColors.primaryLight,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.school_outlined,
                        size: 24, color: AppColors.primary),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Need tutoring in a new subject?',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _labelMd.copyWith(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          'Explore peer mentors ready to swap skills.',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _bodyMd.copyWith(color: _textMuted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  _PressScale(
                    scale: 0.95,
                    child: _InkBox(
                      color: AppColors.primary,
                      radius: BorderRadius.circular(8),
                      shadows: _shadowSm,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      // TODO: navigate to Find Tutors.
                      onTap: () {},
                      child: Text('Browse',
                          style: _labelSm.copyWith(color: Colors.white)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// Private building blocks
// =============================================================================

/// Fixed top bar: 64dp, translucent surface + blur, soft shadow.
class _Header extends StatelessWidget {
  final Stream<int> pointsStream;
  const _Header({required this.pointsStream});

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;

    return DecoratedBox(
      decoration: const BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Color(0x0A000000),
            offset: Offset(0, 1),
            blurRadius: 8,
          ),
        ],
      ),
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Material(
            color: AppColors.background.withValues(alpha: 0.8),
            child: Padding(
              padding: EdgeInsets.only(top: top),
              child: SizedBox(
                height: _headerHeight,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: _gutter),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          'Sessions Dashboard',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _headlineMd.copyWith(letterSpacing: -0.5),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: _accentFixed,
                              borderRadius: BorderRadius.circular(9999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.token_outlined,
                                    size: 16, color: _accentDark),
                                const SizedBox(width: 6),
                                StreamBuilder<int>(
                                  stream: pointsStream,
                                  builder: (context, snap) => Text(
                                    '${snap.data ?? 0} pts',
                                    style: _labelMd.copyWith(
                                        color: _onAccentFixed),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          // TODO: open notifications.
                          InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () {},
                            child: const SizedBox(
                              width: 44,
                              height: 44,
                              child: Icon(Icons.notifications_outlined,
                                  size: 22, color: _textMuted),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            width: 32,
                            height: 32,
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.person,
                                size: 18, color: Colors.white),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Fixed bottom navigation: 64dp, translucent surface + blur.
class _BottomNav extends StatelessWidget {
  const _BottomNav();

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;

    return DecoratedBox(
      decoration: const BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Color(0x0D000000),
            offset: Offset(0, -1),
            blurRadius: 12,
          ),
        ],
      ),
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Material(
            color: AppColors.background.withValues(alpha: 0.85),
            child: Padding(
              padding: EdgeInsets.only(bottom: bottom),
              child: const SizedBox(
                height: _navHeight,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    children: [
                      // TODO: wire these to your navigation.
                      _NavItem(icon: Icons.home_outlined, label: 'Home'),
                      _NavItem(icon: Icons.search, label: 'Find Tutors'),
                      _NavItem(
                        icon: Icons.event_available_outlined,
                        label: 'Sessions',
                        active: true,
                      ),
                      _NavItem(
                        icon: Icons.account_circle_outlined,
                        label: 'Profile',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback? onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    this.active = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.primary : _textMuted;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 24, color: color),
                const SizedBox(height: 2),
                Text(label, style: _labelSm.copyWith(color: color)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// White card: 12px radius, shadow-sm, no border.
class _SurfaceCard extends StatelessWidget {
  final Widget child;
  final double padding;
  const _SurfaceCard({required this.child, this.padding = 16});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: _shadowSm,
      ),
      child: Padding(padding: EdgeInsets.all(padding), child: child),
    );
  }
}

/// One session card (header + badges + info block + actions).
class _SessionCard extends StatelessWidget {
  final String name;
  final String subtitle;
  final String imageUrl;
  final Color dotColor;
  final Widget statusPill;
  final List<Widget> badges;
  final Widget infoBlock;
  final Widget actions;

  const _SessionCard({
    required this.name,
    required this.subtitle,
    required this.imageUrl,
    required this.dotColor,
    required this.statusPill,
    required this.badges,
    required this.infoBlock,
    required this.actions,
  });

  @override
  Widget build(BuildContext context) {
    return _SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    SizedBox(
                      width: 48,
                      height: 48,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          DecoratedBox(
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              boxShadow: _shadowSm,
                            ),
                            child: ClipOval(
                              child: imageUrl.isEmpty
                                  ? _avatarFallback()
                                  : Image.network(
                                      imageUrl,
                                      width: 48,
                                      height: 48,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) =>
                                          _avatarFallback(),
                                    ),
                            ),
                          ),
                          Positioned(
                            right: -4,
                            bottom: -4,
                            child: Container(
                              width: 16,
                              height: 16,
                              alignment: Alignment.center,
                              decoration: const BoxDecoration(
                                color: AppColors.surface,
                                shape: BoxShape.circle,
                              ),
                              child: Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: dotColor,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _titleMd),
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _bodyMd.copyWith(color: _textMuted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              statusPill,
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: badges,
            ),
          ),
          infoBlock,
          Padding(padding: const EdgeInsets.only(top: 8), child: actions),
        ],
      ),
    );
  }

  Widget _avatarFallback() => Container(
        width: 48,
        height: 48,
        color: AppColors.surfaceLight,
        child: const Icon(Icons.person, size: 24, color: AppColors.primary),
      );
}

/// Capsule: icon + label (status, meta badges).
class _Pill extends StatelessWidget {
  final Color color;
  final Color textColor;
  final IconData icon;
  final Color? iconColor;
  final double iconSize;
  final String text;
  final bool semibold;
  final double gap;

  const _Pill({
    required this.color,
    required this.textColor,
    required this.icon,
    required this.iconSize,
    required this.text,
    required this.gap,
    this.iconColor,
    this.semibold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(9999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: iconSize, color: iconColor ?? textColor),
          SizedBox(width: gap),
          Text(
            text,
            style: _labelSm.copyWith(
              color: textColor,
              fontWeight: semibold ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

/// Tinted block holding the time / location rows.
class _InfoBlock extends StatelessWidget {
  final Color color;
  final List<Widget> rows;
  const _InfoBlock({required this.color, required this.rows});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: rows,
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String text;

  /// First row style (label-md, on-surface) vs. secondary row (body-md, muted).
  final bool primary;
  final bool truncate;
  final Color? textColor;

  const _InfoRow({
    required this.icon,
    required this.iconColor,
    required this.text,
    this.primary = false,
    this.truncate = false,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final style = primary
        ? _labelMd.copyWith(color: AppColors.textPrimary)
        : _bodyMd.copyWith(color: textColor ?? _textMuted);

    return Row(
      children: [
        Icon(icon, size: 18, color: iconColor),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            maxLines: truncate ? 1 : null,
            overflow: truncate ? TextOverflow.ellipsis : TextOverflow.clip,
            style: style,
          ),
        ),
      ],
    );
  }
}

/// Card action button (active:scale-[0.98], shadow-sm, 8px radius).
class _CardButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final IconData? trailingIcon;
  final Color color;
  final Color textColor;
  final bool small;
  final double horizontalPadding;
  final VoidCallback? onTap;

  const _CardButton({
    required this.label,
    required this.color,
    required this.textColor,
    this.icon,
    this.trailingIcon,
    this.small = false,
    this.horizontalPadding = 12,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _PressScale(
      scale: 0.98,
      child: _InkBox(
        color: color,
        radius: BorderRadius.circular(8),
        shadows: _shadowSm,
        padding: EdgeInsets.symmetric(
          horizontal: horizontalPadding,
          vertical: small ? 8 : 10,
        ),
        onTap: onTap,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 18, color: textColor),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: (small ? _labelMd : _labelLg).copyWith(color: textColor),
              ),
            ),
            if (trailingIcon != null) ...[
              const SizedBox(width: 6),
              Icon(trailingIcon, size: 18, color: textColor),
            ],
          ],
        ),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  final String label;
  final String? badge;
  final Color? badgeColor;
  final Color? badgeTextColor;
  final bool selected;
  final VoidCallback onTap;

  const _TabButton({
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge,
    this.badgeColor,
    this.badgeTextColor,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(8);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: selected ? AppColors.surface : Colors.transparent,
        borderRadius: radius,
        boxShadow: selected ? _shadowSm : null,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _labelMd.copyWith(
                      color: selected ? AppColors.primary : _textMuted,
                    ),
                  ),
                ),
                if (badge != null) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                    decoration: BoxDecoration(
                      color: badgeColor,
                      borderRadius: BorderRadius.circular(9999),
                    ),
                    child: Text(badge!,
                        style: _labelSm.copyWith(color: badgeTextColor)),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Tappable filled box (buttons, chips) that keeps its ink visible.
class _InkBox extends StatelessWidget {
  final Color color;
  final BorderRadius radius;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;
  final List<BoxShadow>? shadows;
  final Widget child;

  const _InkBox({
    required this.color,
    required this.radius,
    required this.child,
    this.onTap,
    this.padding,
    this.shadows,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: radius, boxShadow: shadows),
      child: Material(
        color: color,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Container(
            padding: padding,
            alignment: Alignment.center,
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Scales the child down while pressed (`active:scale-*` in the design).
class _PressScale extends StatefulWidget {
  final Widget child;
  final double scale;
  const _PressScale({required this.child, required this.scale});

  @override
  State<_PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<_PressScale> {
  bool _pressed = false;

  void _set(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _pressed ? widget.scale : 1.0,
        duration: const Duration(milliseconds: 100),
        child: widget.child,
      ),
    );
  }
}