import 'package:cloud_firestore/cloud_firestore.dart';

/// بيرفع المدرّسين التجريبيين لـ Firestore (مرة واحدة بس).
///
/// الاستخدام: في main.dart بعد Firebase.initializeApp حطي مؤقتًا:
///     await TutorsSeeder.seed();
/// شغّلي التطبيق مرة، وبعدها امسحي السطر.
/// آمن لو اتشغّل أكتر من مرة (بيكتب فوق نفس الـ Documents بنفس الـ IDs).
class TutorsSeeder {
  TutorsSeeder._();

  static Future<void> seed() async {
    final db = FirebaseFirestore.instance;
    final batch = db.batch();

    for (final tutor in _tutors) {
      final data = Map<String, dynamic>.from(tutor);
      final id = data.remove('id') as String;
      final reviews = (data.remove('reviews') as List<dynamic>)
          .cast<Map<String, dynamic>>();

      final tutorRef = db.collection('tutors').doc(id);
      batch.set(tutorRef, data);

      for (var i = 0; i < reviews.length; i++) {
        batch.set(tutorRef.collection('reviews').doc('review-${i + 1}'), {
          ...reviews[i],
          'createdAt': Timestamp.fromDate(
            DateTime.now().subtract(Duration(days: (i * 7) + 2)),
          ),
        });
      }
    }

    await batch.commit();
  }

  static final List<Map<String, dynamic>> _tutors = [
    {
      'id': 'marcus-vance',
      'name': 'Marcus Vance',
      'university': 'Stanford',
      'major': 'B.S. Computer Science',
      'verifiedLabel': 'Verified Stanford Student',
      'rating': 4.9,
      'reviewsCount': 32,
      'hoursTaught': 48,
      'pricePerHour': 10,
      'isVerified': false,
      'isOnline': true,
      'availableThisWeek': true,
      'imageUrl': null,
      'aboutBadge': 'CS106B TA',
      'about':
          "Hey! I'm a junior majoring in CS. I've been a TA for CS106B and love "
          'helping students debug tricky pointers, master algorithmic '
          "thinking, and build confidence in Python and C++. Let's connect "
          'and ace your midterms!',
      'timezone': 'PST Timezone',
      'responseNote': 'Quick responder (usually within 2 hours)',
      'skills': [
        {'name': 'Python', 'iconKey': 'terminal', 'isExpert': true},
        {
          'name': 'Data Structures & Algorithms',
          'iconKey': 'tree',
          'isExpert': false,
        },
        {'name': 'C++', 'iconKey': 'code', 'isExpert': false},
        {
          'name': 'Object-Oriented Programming',
          'iconKey': 'oop',
          'isExpert': false,
        },
        {'name': 'Git & GitHub', 'iconKey': 'git', 'isExpert': false},
      ],
      'availability': [
        {
          'day': 'Wednesdays',
          'time': '4:00 PM – 7:00 PM',
          'iconKey': 'calendar',
          'isAvailable': true,
        },
        {
          'day': 'Thursdays',
          'time': '2:00 PM – 6:00 PM',
          'iconKey': 'calendar',
          'isAvailable': true,
        },
        {
          'day': 'Saturdays',
          'time': '10:00 AM – 2:00 PM',
          'iconKey': 'weekend',
          'isAvailable': true,
        },
      ],
      'reviews': [
        {
          'name': 'Emily T.',
          'subtitle': 'CS106B Student',
          'stars': 5,
          'timeAgo': '2 days ago',
          'comment':
              '“Marcus explained binary search trees so clearly! We solved two '
              'past exam problems together and he walked me through '
              'recursive thinking patiently.”',
          'imageUrl': null,
        },
        {
          'name': 'Liam R.',
          'subtitle': 'Intro to Python',
          'stars': 5,
          'timeAgo': '1 week ago',
          'comment':
              '“Great tutor. Super patient with debugging my Python '
              'assignments. Made sure I actually understood list '
              'comprehensions instead of just feeding me answers.”',
          'imageUrl': null,
        },
      ],
    },
    {
      'id': 'sophia-patel',
      'name': 'Sophia Patel',
      'university': 'Stanford',
      'major': 'Cognitive Science',
      'verifiedLabel': 'Verified Stanford Student',
      'rating': 5.0,
      'reviewsCount': 41,
      'hoursTaught': 52,
      'pricePerHour': 10,
      'isVerified': true,
      'isOnline': true,
      'availableThisWeek': true,
      'imageUrl': null,
      'aboutBadge': 'HCI Mentor',
      'about':
          'Senior in Cognitive Science with a passion for design. I help '
          'students go from rough ideas to polished Figma prototypes and '
          'run user research that actually informs the design.',
      'timezone': 'PST Timezone',
      'responseNote': 'Quick responder (usually within 3 hours)',
      'skills': [
        {'name': 'UI Design', 'iconKey': 'design', 'isExpert': true},
        {'name': 'Figma', 'iconKey': 'design', 'isExpert': false},
        {'name': 'User Research', 'iconKey': 'research', 'isExpert': false},
      ],
      'availability': [
        {
          'day': 'Mondays',
          'time': '3:00 PM – 6:00 PM',
          'iconKey': 'calendar',
          'isAvailable': true,
        },
        {
          'day': 'Fridays',
          'time': '1:00 PM – 4:00 PM',
          'iconKey': 'calendar',
          'isAvailable': true,
        },
      ],
      'reviews': [
        {
          'name': 'Noah B.',
          'subtitle': 'Intro to HCI',
          'stars': 5,
          'timeAgo': '3 days ago',
          'comment':
              '“Sophia helped me turn a messy sketch into a clean prototype '
              'in one session. Super clear feedback.”',
          'imageUrl': null,
        },
      ],
    },
    {
      'id': 'david-kim',
      'name': 'David Kim',
      'university': 'Stanford',
      'major': 'Mechanical Engineering',
      'verifiedLabel': 'Verified Stanford Student',
      'rating': 4.8,
      'reviewsCount': 18,
      'hoursTaught': 30,
      'pricePerHour': 10,
      'isVerified': false,
      'isOnline': false,
      'availableThisWeek': false,
      'imageUrl': null,
      'aboutBadge': 'Physics TA',
      'about':
          'Mechanical Engineering student who loves breaking down tough '
          'physics and calculus problems step by step, and getting '
          'comfortable with MATLAB for coursework.',
      'timezone': 'PST Timezone',
      'responseNote': 'Usually replies within a day',
      'skills': [
        {'name': 'Physics I', 'iconKey': 'science', 'isExpert': true},
        {'name': 'Calculus II', 'iconKey': 'math', 'isExpert': false},
        {'name': 'MATLAB', 'iconKey': 'code', 'isExpert': false},
      ],
      'availability': [
        {
          'day': 'Tuesdays',
          'time': '5:00 PM – 8:00 PM',
          'iconKey': 'calendar',
          'isAvailable': false,
        },
        {
          'day': 'Sundays',
          'time': '11:00 AM – 2:00 PM',
          'iconKey': 'weekend',
          'isAvailable': true,
        },
      ],
      'reviews': [
        {
          'name': 'Ava S.',
          'subtitle': 'Physics I Student',
          'stars': 5,
          'timeAgo': '2 weeks ago',
          'comment':
              '“David is patient and explains every step. My mechanics '
              'problem sets finally make sense.”',
          'imageUrl': null,
        },
      ],
    },
  ];
}
