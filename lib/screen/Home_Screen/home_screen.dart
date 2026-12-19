
import 'package:flutter/material.dart';
import 'package:meal_manager/screen/Meal_Screen/meal_screen.dart';

import '../../constants/app_colour.dart';
import '../../service/auth_service.dart';
import '../../service/house_service.dart';
import '../Add_membar/add_membar_screen.dart';
import '../Bazar_screen/bazar_screen.dart';
import '../Deposit_screen/diposit_screen.dart';
import '../Settings/Settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final AuthService authService = AuthService();
  final HouseService houseService = HouseService();

  late Stream<List<Map<String, String>>> membersStream;

  DateTime selectedMonth = DateTime.now();

  String currentUserRole = '';

  @override
  void initState() {
    super.initState();

    membersStream = houseService.getHouseMembers();

    loadCurrentUserRole();
  }

  Future<void> loadCurrentUserRole() async {
    final role = await houseService.getCurrentUserRole();

    if (!mounted) return;

    setState(() {
      currentUserRole = role.toLowerCase();
    });
  }

  void refreshMembers() {
    setState(() {
      membersStream = houseService.getHouseMembers();
    });
  }

  // Owner First, Then Other Members
  void sortMembers(List<Map<String, String>> members) {
    members.sort((a, b) {
      final roleA = (a['role'] ?? 'member').toLowerCase();
      final roleB = (b['role'] ?? 'member').toLowerCase();

      if (roleA == 'owner' && roleB != 'owner') {
        return -1;
      }

      if (roleA != 'owner' && roleB == 'owner') {
        return 1;
      }

      return 0;
    });
  }

  String get monthName {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    return '${months[selectedMonth.month - 1]} ${selectedMonth.year}';
  }

  void changeMonth(int amount) {
    setState(() {
      selectedMonth = DateTime(
        selectedMonth.year,
        selectedMonth.month + amount,
      );
    });
  }

  // Dashboard Summary Card
  Widget summaryCard({
    required String title,
    required String value,
    required IconData icon,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.45),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                height: 42,
                width: 42,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: AppColors.primary,
                  size: 22,
                ),
              ),
              Icon(
                Icons.trending_up_rounded,
                color: AppColors.primary.withValues(alpha: 0.5),
                size: 19,
              ),
            ],
          ),

          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: TextStyle(
                  color: AppColors.secondaryText.withValues(alpha: 0.7),
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Delete Member Confirmation
  Future<void> confirmDeleteMember(
      Map<String, String> member,
      ) async {
    if (currentUserRole != 'owner') return;

    final memberUid = member['uid'] ?? '';

    if (memberUid.isEmpty) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.card,
          title: const Text(
            'Remove Member',
            style: TextStyle(color: Colors.white),
          ),
          content: Text(
            'Are you sure you want to remove ${member['name']} from this house?',
            style: const TextStyle(
              color: AppColors.secondaryText,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context, false);
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context, true);
              },
              child: const Text(
                'Remove',
                style: TextStyle(color: Colors.redAccent),
              ),
            ),
          ],
        );
      },
    );

    if (confirm != true || !mounted) return;

    try {
      await houseService.deleteHouseMember(
        memberUid: memberUid,
      );

      if (!mounted) return;

      refreshMembers();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Member removed successfully'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to remove member: $e'),
        ),
      );
    }
  }

  // Home Screen Member Card
  Widget homeMemberCard(
      Map<String, String> member,
      int index,
      ) {
    final name = member['name'] ?? 'Unknown';
    final role = member['role'] ?? 'member';
    final number = member['number'] ?? '';
    final room = member['room'] ?? '';

    final isOwner = role.toLowerCase() == 'owner';

    final canDelete = currentUserRole == 'owner' && !isOwner;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isOwner
              ? AppColors.primary.withValues(alpha: 0.69)
              : AppColors.primary.withValues(alpha: 0.69),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            height: 54,
            width: 54,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [
                  Colors.cyanAccent.withValues(alpha: 0.28),
                  Colors.cyanAccent.withValues(alpha: 0.08),
                ],
              ),
              border: Border.all(
                color: Colors.cyanAccent.withValues(alpha: 0.5),
                width: 1.3,
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : '?',
              style: const TextStyle(
                color: Colors.cyanAccent,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          const SizedBox(width: 13),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 7,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isOwner
                            ? AppColors.primary.withValues(alpha: 0.15)
                            : Colors.redAccent.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        isOwner ? 'OWNER' : 'MEMBER',
                        style: TextStyle(
                          color: isOwner
                              ? AppColors.primary
                              : Colors.red.shade100,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 9),

                Row(
                  children: [
                    const Icon(
                      Icons.phone_outlined,
                      color: Colors.cyanAccent,
                      size: 15,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        number.isEmpty ? 'No phone number' : number,
                        style: const TextStyle(
                          color: Colors.cyanAccent,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),

                // Room / ID - Owner and Member
                if (room.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(
                        Icons.meeting_room_outlined,
                        color: AppColors.primary,
                        size: 15,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        'Room / ID: $room',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          if (canDelete)
            Container(
              height: 38,
              width: 38,
              decoration: BoxDecoration(
                color: Colors.redAccent.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(12),
              ),
              child: IconButton(
                padding: EdgeInsets.zero,
                onPressed: () {
                  confirmDeleteMember(member);
                },
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: Colors.redAccent,
                  size: 21,
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Map<String, String>>>(
      stream: membersStream,
      builder: (context, snapshot) {
        // Copy the list before sorting
        final members = List<Map<String, String>>.from(
          snapshot.data ?? [],
        );

        // Always keep Owner at the top
        sortMembers(members);

        return Scaffold(
          backgroundColor: AppColors.background,

          appBar: AppBar(
            backgroundColor: AppColors.background,
            elevation: 0,
            title: const Text(
              'Meal Manager',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            actions: [
              IconButton(
                onPressed: () async {
                  await authService.logout();
                },
                icon: const Icon(
                  Icons.logout_rounded,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),

          body: SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Month Selector
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.secondaryText.withValues(alpha: 0.15),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        onPressed: () => changeMonth(-1),
                        icon: const Icon(
                          Icons.chevron_left_rounded,
                          color: AppColors.primary,
                        ),
                      ),

                      Text(
                        monthName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      IconButton(
                        onPressed: () => changeMonth(1),
                        icon: const Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 25),

                // Dashboard Title
                const Text(
                  'Dashboard',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 15),

                // Dashboard Grid
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 13,
                  mainAxisSpacing: 15,
                  childAspectRatio: 1.02,
                  children: [
                    summaryCard(
                      title: 'Total Meal',
                      value: '0',
                      subtitle: 'Monthly meal count',
                      icon: Icons.restaurant,
                    ),

                    summaryCard(
                      title: 'Total Bazar',
                      value: '৳ 0',
                      subtitle: 'Monthly expenses',
                      icon: Icons.shopping_basket_outlined,
                    ),

                    summaryCard(
                      title: 'Meal Rate',
                      value: '৳ 0.00',
                      subtitle: 'Cost per meal',
                      icon: Icons.calculate_outlined,
                    ),

                    summaryCard(
                      title: 'Deposit',
                      value: '৳ 0',
                      subtitle: 'Total deposited amount',
                      icon: Icons.account_balance_wallet_outlined,
                    ),
                  ],
                ),

                const SizedBox(height: 25),

                // Join House Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => MembersScreen(
                            members: members,
                          ),
                        ),
                      );

                      refreshMembers();
                    },
                    icon: const Icon(Icons.group_add_rounded),
                    label: const Text('Join House'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 25),

                // Member List Header
                const Text(
                  'Member List',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 15),

                if (snapshot.hasError)
                  const Center(
                    child: Text(
                      'Failed to load members',
                      style: TextStyle(
                        color: Colors.redAccent,
                      ),
                    ),
                  )
                else if (snapshot.connectionState ==
                    ConnectionState.waiting &&
                    !snapshot.hasData)
                  const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primary,
                    ),
                  )
                else if (members.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 20),
                        child: Text(
                          'No members found',
                          style: TextStyle(
                            color: AppColors.secondaryText,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    )
                  else
                    ...List.generate(
                      members.length,
                          (index) => homeMemberCard(
                        members[index],
                        index,
                      ),
                    ),
              ],
            ),
          ),

          // Bottom Navigation
          bottomNavigationBar: BottomNavigationBar(
            backgroundColor: AppColors.card,
            selectedItemColor: AppColors.primary,
            unselectedItemColor: AppColors.secondaryText,
            type: BottomNavigationBarType.fixed,
            currentIndex: 0,
            onTap: (index) {
              if (index == 0) return;

              Widget screen;

              switch (index) {
                case 1:
                  screen = const BazarScreen();
                  break;

                case 2:
                  screen = MealsScreen(members: members);
                  break;

                case 3:
                  screen = const DepositScreen();
                  break;

                case 4:
                  screen = const SettingsScreen();
                  break;

                default:
                  return;
              }

              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => screen,
                ),
              ).then((_) {
                refreshMembers();
                loadCurrentUserRole();
              });
            },
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.home_rounded),
                label: 'Home',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.shopping_cart_outlined),
                label: 'Bazar',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.restaurant_menu_rounded),
                label: 'Meals',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.account_balance_wallet_outlined),
                label: 'Deposit',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.settings_outlined),
                label: 'Settings',
              ),
            ],
          ),
        );
      },
    );
  }
}
