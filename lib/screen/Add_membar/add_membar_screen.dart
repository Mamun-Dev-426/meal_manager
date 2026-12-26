
import 'package:flutter/material.dart';

import '../../constants/app_colour.dart';
import '../../service/house_service.dart';

class MembersScreen extends StatefulWidget {
  final List<Map<String, String>> members;

  const MembersScreen({super.key, required this.members});

  @override
  State<MembersScreen> createState() => _MembersScreenState();
}

class _MembersScreenState extends State<MembersScreen> {
  final HouseService houseService = HouseService();

  final TextEditingController pinController = TextEditingController();
  final TextEditingController nameController = TextEditingController();
  final TextEditingController numberController = TextEditingController();
  final TextEditingController roomController = TextEditingController();

  late List<Map<String, String>> members;

  bool isLoading = false;
  bool isOwner = false;
  bool isDeleting = false;

  @override
  void initState() {
    super.initState();

    members = List<Map<String, String>>.from(widget.members);

    sortMembers();
    loadUserRole();
  }

  // Owner First, Then Other Members
  void sortMembers() {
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

  // Load Current User Role
  Future<void> loadUserRole() async {
    try {
      final role = await houseService.getCurrentUserRole();

      if (!mounted) return;

      setState(() {
        isOwner = role.toLowerCase() == 'owner';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isOwner = false;
      });
    }
  }

  // Join House
  Future<void> joinHouse() async {
    final pin = pinController.text.trim();
    final name = nameController.text.trim();
    final number = numberController.text.trim();
    final room = roomController.text.trim();

    if (pin.isEmpty || name.isEmpty || number.isEmpty || room.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill in all fields'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    if (pin.length != 8 || int.tryParse(pin) == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid 8-digit House Pin'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      isLoading = true;
    });

    try {
      await houseService.joinHouse(
        housePin: pin,
        memberName: name,
        number: number,
        room: room,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Successfully joined the house!'),
          duration: Duration(seconds: 2),
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          duration: const Duration(seconds: 3),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  // Delete Member
  Future<void> deleteMember(Map<String, String> member) async {
    final memberUid = member['uid'] ?? '';
    final memberName = member['name'] ?? 'Member';

    if (!isOwner) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Only House Owner can delete members.'),
        ),
      );
      return;
    }

    if (memberUid.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Member ID not found.'),
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.card,
          title: const Text(
            'Delete Member?',
            style: TextStyle(color: Colors.white),
          ),
          content: Text(
            'Are you sure you want to delete $memberName?',
            style: const TextStyle(
              color: AppColors.secondaryText,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text(
                'Cancel',
                style: TextStyle(
                  color: AppColors.secondaryText,
                ),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text(
                'Delete',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      isDeleting = true;
    });

    try {
      await houseService.deleteHouseMember(memberUid: memberUid);

      if (!mounted) return;

      setState(() {
        members.removeWhere((item) => item['uid'] == memberUid);
        sortMembers();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Member deleted successfully.'),
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
          ),
          duration: const Duration(seconds: 3),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isDeleting = false;
        });
      }
    }
  }

  // Custom TextField
  Widget customTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    int? maxLength,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      maxLength: maxLength,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 14,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(
          color: Colors.grey,
          fontSize: 13,
        ),
        counterText: '',
        prefixIcon: Icon(
          icon,
          color: AppColors.primary,
        ),
        filled: true,
        fillColor: AppColors.card,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 18,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: AppColors.primary.withValues(alpha: 0.5),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: AppColors.primary,
            width: 1.5,
          ),
        ),
      ),
    );
  }

  // Member Card
  Widget memberCard(Map<String, String> member, int index) {
    final name = member['name'] ?? 'User';
    final number = member['number'] ?? '';
    final room = member['room'] ?? '';
    final role = (member['role'] ?? 'member').toLowerCase();
    final isMemberOwner = role == 'owner';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isMemberOwner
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
          // Profile Avatar
          Container(
            height: 54,
            width: 54,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.cyanAccent.withValues(alpha: 0.28),
                  Colors.cyanAccent.withValues(alpha: 0.28),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.cyanAccent.withValues(alpha: 0.5),
                width: 1.3,
              ),
            ),
            child: Center(
              child: Text(
                name.isNotEmpty ? name[0].toUpperCase() : '?',
                style: const TextStyle(
                  color: Colors.cyanAccent,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),

          const SizedBox(width: 14),

          // Member Information
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Name and Role
                Wrap(
                  spacing: 7,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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
                        color: isMemberOwner
                            ? AppColors.primary.withValues(alpha: 0.15)
                            : Colors.redAccent.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        isMemberOwner ? 'OWNER' : 'MEMBER',
                        style: TextStyle(
                          color: isMemberOwner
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

                const SizedBox(height: 10),

                // Phone Number
                if (number.isNotEmpty)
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
                          number,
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
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      const Icon(
                        Icons.meeting_room_outlined,
                        color: AppColors.primary,
                        size: 15,
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          'Room / ID: $room',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          // Delete Button - Owner Only
          if (isOwner && !isMemberOwner) ...[
            const SizedBox(width: 5),
            Container(
              height: 38,
              width: 38,
              decoration: BoxDecoration(
                color: Colors.redAccent.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(12),
              ),
              child: IconButton(
                padding: EdgeInsets.zero,
                onPressed: isDeleting
                    ? null
                    : () => deleteMember(member),
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: Colors.redAccent,
                  size: 21,
                ),
                tooltip: 'Delete Member',
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  void dispose() {
    pinController.dispose();
    nameController.dispose();
    numberController.dispose();
    roomController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,

      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: const Text(
          'Members',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Total Members Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.4),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Total Members',
                      style: TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 14,
                      ),
                    ),

                    const SizedBox(height: 10),

                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '${members.length}',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 30,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 25),

              // Join House Title
              const Text(
                'Join House',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 15),

              // Member Name
              customTextField(
                controller: nameController,
                hint: 'Enter Member Name',
                icon: Icons.person_outline,
              ),

              const SizedBox(height: 15),

              // Number
              customTextField(
                controller: numberController,
                hint: 'Enter Number',
                icon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
              ),

              const SizedBox(height: 15),

              // Room / Student ID
              customTextField(
                controller: roomController,
                hint: 'Room No Or Student ID',
                icon: Icons.meeting_room_outlined,
              ),

              const SizedBox(height: 15),

              // House Pin
              customTextField(
                controller: pinController,
                hint: 'Enter 8-Digit House Pin',
                icon: Icons.vpn_key_outlined,
                keyboardType: TextInputType.number,
                maxLength: 8,
              ),

              const SizedBox(height: 18),

              // Join House Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: isLoading ? null : joinHouse,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.black,
                    disabledBackgroundColor:
                    AppColors.primary.withValues(alpha: 0.5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: isLoading
                      ? const SizedBox(
                    height: 23,
                    width: 23,
                    child: CircularProgressIndicator(
                      color: Colors.black,
                      strokeWidth: 2.5,
                    ),
                  )
                      : const Text(
                    'Join House',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 28),

              // Member List
              const Text(
                'Member List',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 15),

              if (members.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(25),
                    child: Text(
                      'No members added yet',
                      style: TextStyle(
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ),
                )
              else
                ...List.generate(
                  members.length,
                      (index) => memberCard(members[index], index),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
