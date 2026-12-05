import 'package:flutter/material.dart';

import '../../data/services/current_user_service.dart';

/// بتبني أي Widget بناءً على بيانات المستخدم الحالي (الاسم ورصيد النقاط).
///
/// مثال:
///   CurrentUserBuilder(
///     builder: (context, user) => Text('${user.pointsBalance} pts'),
///   )
class CurrentUserBuilder extends StatefulWidget {
  final Widget Function(BuildContext context, UserSummary user) builder;

  const CurrentUserBuilder({super.key, required this.builder});

  @override
  State<CurrentUserBuilder> createState() => _CurrentUserBuilderState();
}

class _CurrentUserBuilderState extends State<CurrentUserBuilder> {
  late final Stream<UserSummary> _stream = CurrentUserService.watch();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<UserSummary>(
      stream: _stream,
      initialData: UserSummary.empty,
      builder: (context, snapshot) {
        return widget.builder(context, snapshot.data ?? UserSummary.empty);
      },
    );
  }
}
