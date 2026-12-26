
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../constants/app_colour.dart';
import '../../service/auth_service.dart';
import '../../service/house_service.dart';
import '../aouth/login_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final AuthService authService = AuthService();
  final HouseService houseService = HouseService();

  final TextEditingController houseController =
  TextEditingController();

  final TextEditingController pinController =
  TextEditingController();

  // Owner Information Controllers
  final TextEditingController ownerNameController =
  TextEditingController();

  final TextEditingController ownerNumberController =
  TextEditingController();

  final TextEditingController ownerRoomController =
  TextEditingController();

  String get userEmail =>
      authService.currentUser?.email ?? 'No email available';

  // Get Registered User Name from Firestore
  Future<String> getUserName() async {
    final user = authService.currentUser;

    if (user == null) {
      return 'User';
    }

    try {
      final document = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      if (document.exists) {
        final data = document.data();
        final name = data?['name'];

        if (name != null && name.toString().trim().isNotEmpty) {
          return name.toString();
        }
      }

      return user.displayName ?? 'User';
    } catch (e) {
      return user.displayName ?? 'User';
    }
  }

  @override
  void dispose() {
    houseController.dispose();
    pinController.dispose();
    ownerNameController.dispose();
    ownerNumberController.dispose();
    ownerRoomController.dispose();

    super.dispose();
  }

  // Show Message
  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.white,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // Create House Dialog
  void showCreateHouseDialog() {
    houseController.clear();
    ownerNameController.clear();
    ownerNumberController.clear();
    ownerRoomController.clear();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        bool isLoading = false;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.card,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              title: const Text(
                'Create House',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Owner Name
                    customTextField(
                      controller: ownerNameController,
                      hint: 'Enter Owner Name',
                      icon: Icons.person_outline,
                    ),

                    const SizedBox(height: 12),

                    // Owner Number
                    customTextField(
                      controller: ownerNumberController,
                      hint: 'Enter Number',
                      icon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                    ),

                    const SizedBox(height: 12),

                    // Owner Room / Student ID
                    customTextField(
                      controller: ownerRoomController,
                      hint: 'Room No Or Student ID',
                      icon: Icons.meeting_room_outlined,
                    ),

                    const SizedBox(height: 12),

                    // House Name
                    customTextField(
                      controller: houseController,
                      hint: 'Enter House Name',
                      icon: Icons.home_outlined,
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isLoading
                      ? null
                      : () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text(
                    'Cancel',
                    style: TextStyle(color: Colors.white70),
                  ),
                ),

                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.black,
                  ),
                  onPressed: isLoading
                      ? null
                      : () async {
                    final ownerName =
                    ownerNameController.text.trim();

                    final ownerNumber =
                    ownerNumberController.text.trim();

                    final ownerRoom =
                    ownerRoomController.text.trim();

                    final houseName =
                    houseController.text.trim();

                    if (ownerName.isEmpty ||
                        ownerNumber.isEmpty ||
                        ownerRoom.isEmpty ||
                        houseName.isEmpty) {
                      showMessage('Please fill in all fields');
                      return;
                    }

                    setDialogState(() {
                      isLoading = true;
                    });

                    try {
                      final result =
                      await houseService.createHouse(
                        houseName: houseName,
                        ownerName: ownerName,
                        ownerNumber: ownerNumber,
                        ownerRoom: ownerRoom,
                      );

                      if (!mounted) return;

                      if (dialogContext.mounted) {
                        Navigator.pop(dialogContext);
                      }

                      showHousePinDialog(
                        result['houseName']!,
                        result['housePin']!,
                      );
                    } catch (e) {
                      if (!mounted) return;

                      setDialogState(() {
                        isLoading = false;
                      });

                      showMessage(
                        e.toString().replaceFirst(
                          'Exception: ',
                          '',
                        ),
                      );
                    }
                  },
                  child: isLoading
                      ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.black,
                    ),
                  )
                      : const Text('Create House'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // Show House PIN After Creation
  void showHousePinDialog(String houseName, String pin) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text(
            'House Created!',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                houseName,
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Share this 8 digit House Code with people you want to invite.',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'House Code',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: SelectableText(
                    pin,
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 5,
                    ),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: Text(
                'Done',
                style: TextStyle(
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // Join House Dialog
  void showJoinHouseDialog() {
    pinController.clear();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        bool isLoading = false;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.card,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              title: const Text(
                'Join House',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: customTextField(
                controller: pinController,
                hint: 'Enter 8 Digit House Code',
                icon: Icons.lock_outline,
              ),
              actions: [
                TextButton(
                  onPressed: isLoading
                      ? null
                      : () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text(
                    'Cancel',
                    style: TextStyle(color: Colors.white70),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.black,
                  ),
                  onPressed: isLoading
                      ? null
                      : () async {
                    final pin = pinController.text.trim();

                    if (!RegExp(r'^\d{8}$').hasMatch(pin)) {
                      showMessage(
                        'House Code must be 8 digits',
                      );
                      return;
                    }

                    setDialogState(() {
                      isLoading = true;
                    });

                    try {
                      await houseService.joinHouse(
                        housePin: pin,
                      );

                      if (!mounted) return;

                      if (dialogContext.mounted) {
                        Navigator.pop(dialogContext);
                      }

                      showMessage(
                        'Successfully joined the house!',
                      );
                    } catch (e) {
                      if (!mounted) return;

                      setDialogState(() {
                        isLoading = false;
                      });

                      showMessage(
                        e.toString().replaceFirst(
                          'Exception: ',
                          '',
                        ),
                      );
                    }
                  },
                  child: isLoading
                      ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.black,
                    ),
                  )
                      : const Text('Join'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // Logout Confirmation
  void showLogoutDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text(
            'Logout',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: const Text(
            'Are you sure you want to logout?',
            style: TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text(
                'Cancel',
                style: TextStyle(color: Colors.white70),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                Navigator.pop(dialogContext);

                try {
                  await authService.logout();

                  if (!mounted) return;

                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(
                      builder: (context) => const LoginScreen(),
                    ),
                        (route) => false,
                  );
                } catch (e) {
                  if (mounted) {
                    showMessage('Logout failed: $e');
                  }
                }
              },
              child: const Text('Logout'),
            ),
          ],
        );
      },
    );
  }

  // Custom Text Field
  Widget customTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
  }) {
    final isPinField = controller == pinController;

    return TextField(
      controller: controller,
      keyboardType: isPinField
          ? TextInputType.number
          : keyboardType,
      maxLength: isPinField ? 8 : null,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 14,
      ),
      decoration: InputDecoration(
        counterText: isPinField ? '' : null,
        hintText: hint,
        hintStyle: const TextStyle(
          color: Colors.white54,
          fontSize: 13,
        ),
        prefixIcon: Icon(
          icon,
          color: AppColors.primary,
          size: 20,
        ),
        filled: true,
        fillColor: AppColors.background,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: AppColors.secondaryText.withValues(alpha: 0.2),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: AppColors.primary,
            width: 1.5,
          ),
        ),
      ),
    );
  }

  // Section Title
  Widget sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(
        left: 4,
        bottom: 10,
        top: 18,
      ),
      child: Text(
        title,
        style: TextStyle(
          color: AppColors.primary,
          fontSize: 14,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // Settings Tile
  Widget settingsTile({
    required IconData icon,
    required String title,
    String? subtitle,
    required VoidCallback onTap,
    Color? iconColor,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.secondaryText.withValues(alpha: 0.12),
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 5,
        ),
        leading: Container(
          height: 40,
          width: 40,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(
            icon,
            color: iconColor ?? AppColors.primary,
            size: 21,
          ),
        ),
        title: Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: subtitle == null
            ? null
            : Text(
          subtitle,
          style: const TextStyle(
            color: Colors.white54,
            fontSize: 11,
          ),
        ),
        trailing: const Icon(
          Icons.arrow_forward_ios_rounded,
          color: Colors.white38,
          size: 15,
        ),
        onTap: onTap,
      ),
    );
  }

  // About App Dialog
  void showAboutDialogBox() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          title: Text(
            'Meal Manager',
            style: TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: const Text(
            'Meal Manager helps manage house members, meals, bazar, deposits and monthly meal expenses.',
            style: TextStyle(
              color: Colors.white70,
              height: 1.5,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: Text(
                'Close',
                style: TextStyle(color: AppColors.primary),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Settings',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 10,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ACCOUNT
            sectionTitle('ACCOUNT'),

            // PROFILE CARD
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    height: 55,
                    width: 55,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      Icons.person_rounded,
                      color: AppColors.primary,
                      size: 32,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: FutureBuilder<String>(
                      future: getUserName(),
                      builder: (context, snapshot) {
                        final name =
                        snapshot.connectionState ==
                            ConnectionState.waiting
                            ? 'Loading...'
                            : snapshot.data ?? 'User';

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              userEmail,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: AppColors.secondaryText,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),

            // HOUSE MANAGEMENT
            sectionTitle('HOUSE MANAGEMENT'),

            settingsTile(
              icon: Icons.add_home_work_outlined,
              title: 'Create House',
              subtitle: 'Create your own house',
              onTap: showCreateHouseDialog,
            ),

            settingsTile(
              icon: Icons.meeting_room_outlined,
              title: 'Join House',
              subtitle: 'Join an existing house using 8 digit code',
              onTap: showJoinHouseDialog,
            ),

            settingsTile(
              icon: Icons.home_work_outlined,
              title: 'House Information',
              subtitle: 'View your house details',
              onTap: () {
                showMessage(
                  'House Information will be available soon.',
                );
              },
            ),

            // APP INFORMATION
            sectionTitle('APP INFORMATION'),

            settingsTile(
              icon: Icons.info_outline_rounded,
              title: 'About App',
              subtitle: 'Learn more about Meal Manager',
              onTap: showAboutDialogBox,
            ),

            const SizedBox(height: 12),

            // LOGOUT BUTTON
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: showLogoutDialog,
                icon: const Icon(
                  Icons.logout_rounded,
                  color: Colors.white,
                ),
                label: const Text(
                  'Logout',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                  Colors.redAccent.withValues(alpha: 0.15),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(
                      color: Colors.redAccent.withValues(alpha: 0.35),
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 25),
          ],
        ),
      ),
    );
  }
}
