
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../data/services/points_service.dart';

class PointsWalletScreen extends StatefulWidget {
  const PointsWalletScreen({super.key});

  @override
  State<PointsWalletScreen> createState() => _PointsWalletScreenState();
}

class _PointsWalletScreenState extends State<PointsWalletScreen> {
  String selectedFilter = 'All Activity';

  final PointsService _pointsService = PointsService();

  // Temporary mock transactions
  final List<Map<String, dynamic>> transactions = [
    {
      'title': 'Learned Calculus I',
      'subtitle': 'with Maya Lin',
      'amount': -10,
      'date': 'Oct 24',
      'hours': '1 hr',
    },
    {
      'title': 'Taught UI Design',
      'subtitle': 'to David K.',
      'amount': 10,
      'date': 'Oct 23',
      'hours': '1 hr',
    },
    {
      'title': 'Taught Python Basics',
      'subtitle': 'to Sara K.',
      'amount': 10,
      'date': 'Oct 22',
      'hours': '1 hr',
    },
    {
      'title': 'Welcome Bonus',
      'subtitle': 'Campus onboarding gift',
      'amount': 30,
      'date': 'Oct 20',
      'hours': '',
    },
  ];

  int get balance {
    return transactions.fold<int>(
      0,
      (sum, item) => sum + (item['amount'] as int),
    );
  }

  int get totalEarned {
    return transactions
        .where((item) => item['amount'] > 0)
        .fold<int>(0, (sum, item) => sum + (item['amount'] as int));
  }

  int get totalSpent {
    return transactions
        .where((item) => item['amount'] < 0)
        .fold<int>(0, (sum, item) => sum + (item['amount'] as int).abs());
  }

  List<Map<String, dynamic>> get filteredTransactions {
    if (selectedFilter == 'Earned (+)') {
      return transactions.where((item) => item['amount'] > 0).toList();
    }

    if (selectedFilter == 'Spent (-)') {
      return transactions.where((item) => item['amount'] < 0).toList();
    }

    return transactions;
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Points Wallet'),
        leading: const BackButton(),
        actions: const [
          Icon(Icons.more_vert),
          SizedBox(width: 12),
          CircleAvatar(
            backgroundColor: AppColors.primary,
            child: Icon(Icons.person_outline, color: Colors.white),
          ),
          SizedBox(width: 12),
        ],
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Balance Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _badge('CAMPUS KARMA', AppColors.accentLight),
                      const Row(
                        children: [
                          Icon(Icons.verified, size: 20),
                          SizedBox(width: 5),
                          Text('Active Member'),
                        ],
                      ),
                    ],
                  ),

                  const SizedBox(height: 25),

                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (user == null)
                        const Text('Sign in required')
                      else
                        StreamBuilder<int>(
                          stream: _pointsService.watchPointsBalance(
                            user.uid,
                          ),
                          builder: (context, snapshot) {
                            if (snapshot.hasError) {
                              return const Text(
                                'Error loading balance',
                              );
                            }

                            if (!snapshot.hasData) {
                              return const SizedBox(
                                height: 46,
                                width: 46,
                                child: CircularProgressIndicator(),
                              );
                            }

                            return Text(
                              '${snapshot.data}',
                              style: AppTextStyles.heading1.copyWith(
                                fontSize: 46,
                                fontWeight: FontWeight.bold,
                              ),
                            );
                          },
                        ),

                      const Padding(
                        padding: EdgeInsets.only(bottom: 8, left: 8),
                        child: Text(
                          'pts',
                          style: TextStyle(
                            fontSize: 20,
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const Text(
                    'Campus Points Available',
                    style: TextStyle(fontSize: 18),
                  ),

                  const SizedBox(height: 15),

                  const Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: AppColors.primary,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Earn by teaching, spend by learning. 1 hr = 10 pts.',
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 25),

                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {},
                          icon: const Icon(Icons.add_circle_outline),
                          label: const Text('Offer Tutoring (+pts)'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {},
                          icon: const Icon(Icons.school_outlined),
                          label: const Text('Request Session (-pts)'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryLight,
                            foregroundColor: AppColors.primaryDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Explanation Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.currency_exchange,
                    color: AppColors.primary,
                    size: 32,
                  ),
                  SizedBox(width: 15),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Zero Real Money Economy',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Every 60-minute session you teach credits '
                          '10 points to your wallet. Use them freely '
                          'to learn any subject from fellow students.',
                          style: TextStyle(fontSize: 15, height: 1.6),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Statistics (temporary mock data)
            Row(
              children: [
                Expanded(
                  child: _statCard(
                    'Taught',
                    '2.0 hrs',
                    Icons.person_outline,
                    AppColors.primaryLight,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _statCard(
                    'Learned',
                    '1.0 hr',
                    Icons.school_outlined,
                    AppColors.accentLight,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 30),

            // Ledger Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Points Ledger',
                  style: AppTextStyles.heading3,
                ),
                const Text(
                  'Preview New User State',
                  style: TextStyle(color: AppColors.primary),
                ),
              ],
            ),

            const SizedBox(height: 15),

            // Filters
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _filterButton('All Activity'),
                  _filterButton('Earned (+)'),
                  _filterButton('Spent (-)'),
                ],
              ),
            ),

            const SizedBox(height: 15),

            // Transactions (temporary mock data)
            if (filteredTransactions.isEmpty)
              _emptyState()
            else
              ...filteredTransactions.map(
                (item) => _transactionCard(item),
              ),

            const SizedBox(height: 20),

            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.shield_outlined,
                    color: AppColors.primary,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Verified university peer-exchange ledger. '
                      'Encrypted & autonomous.',
                      textAlign: TextAlign.center,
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

  Widget _badge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        text,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _statCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: color,
            child: Icon(icon, color: AppColors.primaryDark),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title),
                Text(
                  value,
                  style: AppTextStyles.heading3,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterButton(String title) {
    final isSelected = selectedFilter == title;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(title),
        selected: isSelected,
        onSelected: (_) {
          setState(() {
            selectedFilter = title;
          });
        },
        selectedColor: AppColors.primaryLight,
        backgroundColor: AppColors.surfaceLight,
        labelStyle: TextStyle(
          color: isSelected
              ? AppColors.primaryDark
              : AppColors.textPrimary,
        ),
        showCheckmark: isSelected,
      ),
    );
  }

  Widget _transactionCard(Map<String, dynamic> item) {
    final amount = item['amount'] as int;
    final earned = amount > 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 27,
            backgroundColor: earned
                ? AppColors.primaryLight
                : const Color(0xFFFFDADA),
            child: Icon(
              earned ? Icons.south_west : Icons.north_east,
              color: earned ? AppColors.primaryDark : AppColors.error,
            ),
          ),
          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['title'],
                  style: AppTextStyles.heading3,
                ),
                const SizedBox(height: 4),
                Text(
                  '${item['subtitle']}'
                  '${item['hours'] == '' ? '' : '  •  ${item['hours']}'}',
                  style: AppTextStyles.bodySmall,
                ),
              ],
            ),
          ),

          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${amount > 0 ? '+' : ''}$amount pts',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: earned ? AppColors.primary : AppColors.error,
                ),
              ),
              Text(item['date']),
            ],
          ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(30),
      child: const Column(
        children: [
          Icon(
            Icons.account_balance_wallet_outlined,
            size: 55,
            color: AppColors.textHint,
          ),
          SizedBox(height: 12),
          Text(
            'No transactions yet',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 5),
          Text(
            'Your points activity will appear here.',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
