import 'package:flutter/material.dart';

/// الـ IconData مينفعش تتخزن في Firestore، فبنخزن مفتاح نصي (iconKey)
/// وبنحوّله هنا لأيقونة.
class TutorIcons {
  TutorIcons._();

  static const Map<String, IconData> _icons = {
    'terminal': Icons.terminal_rounded,
    'tree': Icons.account_tree_outlined,
    'code': Icons.code_rounded,
    'oop': Icons.integration_instructions_outlined,
    'git': Icons.fork_right_rounded,
    'design': Icons.palette_outlined,
    'research': Icons.groups_outlined,
    'science': Icons.science_outlined,
    'math': Icons.functions_rounded,
    'calendar': Icons.event_available_outlined,
    'weekend': Icons.weekend_outlined,
  };

  static IconData fromKey(String? key) =>
      _icons[key] ?? Icons.lightbulb_outline_rounded;
}
