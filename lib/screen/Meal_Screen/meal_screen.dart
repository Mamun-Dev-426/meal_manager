
import 'package:flutter/material.dart';

import '../../constants/app_colour.dart';
import '../../service/house_service.dart';

class MealsScreen extends StatefulWidget {
  final List<Map<String, String>> members;

  const MealsScreen({
    super.key,
    required this.members,
  });

  @override
  State<MealsScreen> createState() => _MealsScreenState();
}

class _MealsScreenState extends State<MealsScreen> {
  final HouseService houseService = HouseService();

  DateTime selectedDate = DateTime.now();
  DateTime selectedMonth = DateTime.now();

  late Stream<List<Map<String, dynamic>>> mealStream;
  late Future<String> roleFuture;

  String currentUserRole = 'member';

  Map<String, Map<String, int>> dailyRecords = {};

  final Set<String> updatingMeals = {};

  final List<String> mealTypes = [
    'Breakfast',
    'Lunch',
    'Dinner',
  ];

  final List<IconData> mealIcons = [
    Icons.wb_sunny_outlined,
    Icons.wb_twilight,
    Icons.nightlight_outlined,
  ];

  @override
  void initState() {
    super.initState();

    mealStream = houseService.getDailyMealRecords(selectedDate);
    roleFuture = houseService.getCurrentUserRole();

    roleFuture.then((role) async {
      final normalizedRole = role.toLowerCase();

      if (mounted) {
        setState(() {
          currentUserRole = normalizedRole;
        });
      }

      if (normalizedRole == 'owner') {
        try {
          await houseService.ensureDailyMeals();
        } catch (e) {
          if (mounted) {
            showMessage(
              e.toString().replaceFirst('Exception: ', ''),
            );
          }
        }
      }
    });
  }

  String get formattedDate {
    return '${selectedDate.day.toString().padLeft(2, '0')} '
        '${_monthShort(selectedDate.month)}, ${selectedDate.year}';
  }

  String _monthShort(int month) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];

    return months[month - 1];
  }

  String memberId(Map<String, String> member) {
    return member['uid']?.trim().isNotEmpty == true
        ? member['uid']!.trim()
        : member['number']?.trim().isNotEmpty == true
        ? member['number']!.trim()
        : member['name']?.trim() ?? '';
  }

  String memberName(Map<String, String> member) {
    return member['name']?.trim().isNotEmpty == true
        ? member['name']!.trim()
        : 'Unknown Member';
  }

  Map<String, int> getMealData(Map<String, String> member) {
    final id = memberId(member);

    return dailyRecords[id] ??
        {
          'Breakfast': 0,
          'Lunch': 0,
          'Dinner': 0,
        };
  }

  int memberTotal(Map<String, String> member) {
    final data = getMealData(member);

    return data.values.fold(0, (sum, value) => sum + value);
  }

  int get totalBreakfast {
    return widget.members.fold(
      0,
          (sum, member) =>
      sum + (getMealData(member)['Breakfast'] ?? 0),
    );
  }

  int get totalLunch {
    return widget.members.fold(
      0,
          (sum, member) =>
      sum + (getMealData(member)['Lunch'] ?? 0),
    );
  }

  int get totalDinner {
    return widget.members.fold(
      0,
          (sum, member) =>
      sum + (getMealData(member)['Dinner'] ?? 0),
    );
  }

  int get totalMeals => totalBreakfast + totalLunch + totalDinner;

  Future<void> updateMeal(
      Map<String, String> member,
      String type,
      int value,
      ) async {
    if (currentUserRole != 'owner') return;

    final uid = member['uid']?.trim() ?? '';

    if (uid.isEmpty) {
      showMessage('Member ID not found');
      return;
    }

    final updateKey = '${uid}_$type';

    if (updatingMeals.contains(updateKey)) return;

    final current = getMealData(member)[type] ?? 0;

    if (current + value < 0) return;

    setState(() {
      updatingMeals.add(updateKey);
    });

    try {
      await houseService.updateMealCount(
        date: selectedDate,
        memberUid: uid,
        memberName: memberName(member),
        mealType: type,
        change: value,
      );
    } catch (e) {
      if (mounted) {
        showMessage(
          e.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          updatingMeals.remove(updateKey);
        });
      }
    }
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.card,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  void changeMonth(int value) {
    setState(() {
      selectedMonth = DateTime(
        selectedMonth.year,
        selectedMonth.month + value,
      );

      selectedDate = DateTime(
        selectedMonth.year,
        selectedMonth.month,
        1,
      );

      dailyRecords = {};
      mealStream = houseService.getDailyMealRecords(selectedDate);
    });
  }

  Future<void> pickDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppColors.primary,
              surface: AppColors.card,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        selectedDate = picked;
        selectedMonth = DateTime(picked.year, picked.month);
        dailyRecords = {};
        mealStream = houseService.getDailyMealRecords(selectedDate);
      });
    }
  }

  // HEADER

  Widget buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Daily Meals',
          style: TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.2,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Manage your daily meal entries',
          style: TextStyle(
            color: AppColors.secondaryText,
            fontSize: 13,
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }

  // DATE SELECTOR

  Widget buildDateSelector() {
    return InkWell(
      onTap: pickDate,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppColors.secondaryText.withValues(alpha: 0.12),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              height: 46,
              width: 46,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(
                Icons.calendar_month_rounded,
                color: AppColors.primary,
                size: 22,
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Selected Date',
                    style: TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    formattedDate,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: AppColors.primary,
              size: 25,
            ),
          ],
        ),
      ),
    );
  }

  // OWNER / MEMBER STATUS

  Widget buildEntryStatus() {
    final isOwner = currentUserRole == 'owner';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 13,
      ),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.18),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isOwner
                ? Icons.lock_open_rounded
                : Icons.visibility_outlined,
            color: AppColors.primary,
            size: 19,
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              isOwner
                  ? 'Open for meal entries'
                  : 'View meal entries only',
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Container(
            height: 8,
            width: 8,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
          ),
        ],
      ),
    );
  }

  // SUMMARY CARD

  Widget buildSummary() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppColors.cardGradient,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.28),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                height: 44,
                width: 44,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.restaurant_menu_rounded,
                  color: AppColors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  "Today's Total Meals",
                  style: TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '$totalMeals',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: summaryItem(
                  'Breakfast',
                  Icons.wb_sunny_outlined,
                  totalBreakfast,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: summaryItem(
                  'Lunch',
                  Icons.wb_twilight,
                  totalLunch,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: summaryItem(
                  'Dinner',
                  Icons.nightlight_outlined,
                  totalDinner,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget summaryItem(String title, IconData icon, int count) {
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: 14,
        horizontal: 3,
      ),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: AppColors.secondaryText.withValues(alpha: 0.12),
        ),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: AppColors.primary,
            size: 21,
          ),
          const SizedBox(height: 9),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.secondaryText,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 7),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '$count',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // MEMBER CARD

  Widget buildMemberCard(Map<String, String> member) {
    final name = memberName(member);
    final data = getMealData(member);

    return Container(
      margin: const EdgeInsets.only(bottom: 13),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        gradient: AppColors.cardGradient,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.18),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                height: 44,
                width: 44,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Center(
                  child: Text(
                    name.isNotEmpty ? name[0].toUpperCase() : '?',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.15),
                  ),
                ),
                child: Text(
                  '${memberTotal(member)} Meal',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: List.generate(3, (index) {
              final type = mealTypes[index];

              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: index == 2 ? 0 : 8,
                  ),
                  child: buildMealCounter(
                    member,
                    type,
                    mealIcons[index],
                    data[type] ?? 0,
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  // MEAL COUNTER

  Widget buildMealCounter(
      Map<String, String> member,
      String type,
      IconData icon,
      int count,
      ) {
    final isOwner = currentUserRole == 'owner';
    final updateKey = '${memberId(member)}_$type';
    final isUpdating = updatingMeals.contains(updateKey);

    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: 13,
        horizontal: 2,
      ),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: AppColors.secondaryText.withValues(alpha: 0.12),
        ),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: AppColors.primary,
            size: 21,
          ),
          const SizedBox(height: 8),
          Text(
            type,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.secondaryText,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isOwner)
                counterButton(
                  icon: Icons.remove_rounded,
                  onTap: () => updateMeal(member, type, -1),
                  enabled: count > 0 && !isUpdating,
                ),
              if (isOwner) const SizedBox(width: 3),
              isUpdating
                  ? const SizedBox(
                height: 17,
                width: 17,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.primary,
                ),
              )
                  : Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '$count',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              if (isOwner) const SizedBox(width: 3),
              if (isOwner)
                counterButton(
                  icon: Icons.add_rounded,
                  onTap: () => updateMeal(member, type, 1),
                  enabled: !isUpdating,
                  active: true,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget counterButton({
    required IconData icon,
    required VoidCallback onTap,
    required bool enabled,
    bool active = false,
  }) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        height: 25,
        width: 25,
        decoration: BoxDecoration(
          color: active
              ? AppColors.primary.withValues(alpha: 0.12)
              : Colors.transparent,
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          size: 17,
          color: active
              ? AppColors.primary
              : enabled
              ? AppColors.secondaryText
              : AppColors.secondaryText.withValues(alpha: 0.3),
        ),
      ),
    );
  }

  // MAIN BODY

  Widget buildMealBody() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          buildHeader(),
          const SizedBox(height: 20),

          buildDateSelector(),
          const SizedBox(height: 13),

          buildEntryStatus(),
          const SizedBox(height: 20),

          buildSummary(),
          const SizedBox(height: 24),

          Row(
            children: [
              const Expanded(
                child: Text(
                  'Member Meal Entries',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(
                '${widget.members.length} Members',
                style: const TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),

          if (widget.members.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(25),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: AppColors.secondaryText.withValues(alpha: 0.12),
                ),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.people_outline,
                    color: AppColors.secondaryText,
                    size: 36,
                  ),
                  SizedBox(height: 10),
                  Text(
                    'No Members Found',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'Add members from the Member List first.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            )
          else
            ...widget.members.map(buildMemberCard),
        ],
      ),
    );
  }

  // SCREEN

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: Colors.white,
            size: 19,
          ),
        ),
        title: const Text(
          'Meals',
          style: TextStyle(
            color: Colors.white,
            fontSize: 19,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: mealStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Error: ${snapshot.error}',
                style: const TextStyle(color: Colors.white),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                color: AppColors.primary,
              ),
            );
          }

          dailyRecords = {};

          for (final record in snapshot.data ?? []) {
            final uid = record['uid']?.toString() ?? '';

            if (uid.isEmpty) continue;

            dailyRecords[uid] = {
              'Breakfast': (record['Breakfast'] as num?)?.toInt() ?? 0,
              'Lunch': (record['Lunch'] as num?)?.toInt() ?? 0,
              'Dinner': (record['Dinner'] as num?)?.toInt() ?? 0,
            };
          }

          return FutureBuilder<String>(
            future: roleFuture,
            builder: (context, roleSnapshot) {
              if (roleSnapshot.hasData) {
                currentUserRole = roleSnapshot.data!.toLowerCase();
              }

              if (roleSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(
                    color: AppColors.primary,
                  ),
                );
              }

              return buildMealBody();
            },
          );
        },
      ),
    );
  }
}
