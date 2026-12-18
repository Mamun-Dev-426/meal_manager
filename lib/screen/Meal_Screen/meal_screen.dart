
import 'package:flutter/material.dart';
import '../../constants/app_colour.dart';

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
  DateTime selectedDate = DateTime.now();
  DateTime selectedMonth = DateTime.now();

  final Map<String, Map<String, Map<String, int>>> mealRecords = {};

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

  String get dateKey =>
      '${selectedDate.year}-${selectedDate.month}-${selectedDate.day}';

  String get monthName {
    const months = [
      'January', 'February', 'March', 'April',
      'May', 'June', 'July', 'August',
      'September', 'October', 'November', 'December',
    ];

    return '${months[selectedMonth.month - 1]} ${selectedMonth.year}';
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

  // Member number is used as a unique key.
  // If number is unavailable, member name is used.
  String memberId(Map<String, String> member) {
    final number = member['number']?.trim() ?? '';
    final name = member['name']?.trim() ?? '';

    return number.isNotEmpty ? number : name;
  }

  String memberName(Map<String, String> member) {
    return member['name']?.trim().isNotEmpty == true
        ? member['name']!.trim()
        : 'Unknown Member';
  }

  Map<String, int> getMealData(Map<String, String> member) {
    final id = memberId(member);

    mealRecords.putIfAbsent(dateKey, () => {});

    mealRecords[dateKey]!.putIfAbsent(id, () => {
      'Breakfast': 0,
      'Lunch': 0,
      'Dinner': 0,
    });

    return mealRecords[dateKey]![id]!;
  }

  int memberTotal(Map<String, String> member) {
    final data = getMealData(member);

    return data.values.fold(0, (sum, value) => sum + value);
  }

  int get totalBreakfast {
    return widget.members.fold(
      0,
          (sum, member) => sum + (getMealData(member)['Breakfast'] ?? 0),
    );
  }

  int get totalLunch {
    return widget.members.fold(
      0,
          (sum, member) => sum + (getMealData(member)['Lunch'] ?? 0),
    );
  }

  int get totalDinner {
    return widget.members.fold(
      0,
          (sum, member) => sum + (getMealData(member)['Dinner'] ?? 0),
    );
  }

  int get totalMeals =>
      totalBreakfast + totalLunch + totalDinner;

  void updateMeal(
      Map<String, String> member,
      String type,
      int value,
      ) {
    setState(() {
      final data = getMealData(member);
      final current = data[type] ?? 0;

      if (current + value >= 0) {
        data[type] = current + value;
      }
    });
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
      });
    }
  }

  Widget buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Daily Meals',
          style: TextStyle(
            color: Colors.white,
            fontSize: 23,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          'Manage your daily meal entries',
          style: TextStyle(
            color: AppColors.secondaryText,
            fontSize: 13,
          ),
        ),
      ],
    );
  }

  Widget buildMonthSelector() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.secondaryText.withValues(alpha: 0.14),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => changeMonth(-1),
            icon: const Icon(
              Icons.chevron_left,
              color: AppColors.secondaryText,
            ),
          ),
          const Spacer(),
          const Icon(
            Icons.calendar_month_outlined,
            color: AppColors.primary,
            size: 20,
          ),
          const SizedBox(width: 10),
          Text(
            monthName,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
          IconButton(
            onPressed: () => changeMonth(1),
            icon: const Icon(
              Icons.chevron_right,
              color: AppColors.secondaryText,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildDateSelector() {
    return InkWell(
      onTap: pickDate,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: AppColors.secondaryText.withValues(alpha: 0.14),
          ),
        ),
        child: Row(
          children: [
            Container(
              height: 42,
              width: 42,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.calendar_today_outlined,
                color: AppColors.primary,
                size: 20,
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
                  const SizedBox(height: 4),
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
              Icons.keyboard_arrow_down,
              color: AppColors.secondaryText,
            ),
          ],
        ),
      ),
    );
  }

  Widget buildEntryStatus() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.16),
        ),
      ),
      child: const Row(
        children: [
          Icon(
            Icons.lock_open_rounded,
            color: AppColors.primary,
            size: 18,
          ),
          SizedBox(width: 10),
          Text(
            'Open for meal entries',
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          Spacer(),
          Icon(
            Icons.circle,
            color: AppColors.primary,
            size: 8,
          ),
        ],
      ),
    );
  }

  Widget buildSummary() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.22),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                height: 42,
                width: 42,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.restaurant_menu,
                  color: AppColors.primary,
                  size: 21,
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
              Text(
                '$totalMeals',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 29,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 17),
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
        vertical: 13,
        horizontal: 3,
      ),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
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
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.secondaryText,
              fontSize: 10,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '$count',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildMemberCard(Map<String, String> member) {
    final name = memberName(member);
    final data = getMealData(member);

    return Container(
      margin: const EdgeInsets.only(bottom: 13),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.secondaryText.withValues(alpha: 0.14),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                height: 42,
                width: 42,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    name[0].toUpperCase(),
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
                  horizontal: 11,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(20),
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
          const SizedBox(height: 15),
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

  Widget buildMealCounter(
      Map<String, String> member,
      String type,
      IconData icon,
      int count,
      ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: 12,
        horizontal: 2,
      ),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.secondaryText.withValues(alpha: 0.13),
        ),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: AppColors.primary,
            size: 20,
          ),
          const SizedBox(height: 7),
          Text(
            type,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.secondaryText,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 9),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              counterButton(
                icon: Icons.remove,
                onTap: () => updateMeal(member, type, -1),
                enabled: count > 0,
              ),
              const SizedBox(width: 5),
              Text(
                '$count',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 5),
              counterButton(
                icon: Icons.add,
                onTap: () => updateMeal(member, type, 1),
                enabled: true,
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
      child: Icon(
        icon,
        size: 19,
        color: active
            ? AppColors.primary
            : enabled
            ? AppColors.secondaryText
            : AppColors.secondaryText.withValues(alpha: 0.3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 25),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            buildHeader(),
            const SizedBox(height: 20),

            buildMonthSelector(),
            const SizedBox(height: 13),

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
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.people_outline,
                      color: AppColors.secondaryText,
                      size: 35,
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
      ),
    );
  }
}
