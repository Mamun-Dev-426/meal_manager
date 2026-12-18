
import 'package:flutter/material.dart';
import '../../constants/app_colour.dart';
import '../../service/auth_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final AuthService _authService = AuthService();

  final TextEditingController nameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmPasswordController =
  TextEditingController();

  bool isLoading = false;
  bool isPasswordVisible = false;
  bool isConfirmPasswordVisible = false;

  // Register Function
  Future<void> register() async {
    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text;
    final confirmPassword = confirmPasswordController.text;

    if (name.isEmpty ||
        email.isEmpty ||
        password.isEmpty ||
        confirmPassword.isEmpty) {
      showMessage('Please fill in all fields');
      return;
    }

    if (password.length < 6) {
      showMessage('Password must be at least 6 characters');
      return;
    }

    if (password != confirmPassword) {
      showMessage('Passwords do not match');
      return;
    }

    setState(() => isLoading = true);

    try {
      await _authService.register(
        email: email,
        password: password,
        name: name,
      );

      if (!mounted) return;

      showMessage('Account created successfully');

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      showMessage(e.toString());
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  // Show Message
  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // Custom TextField
  Widget customTextField({
    required String hint,
    required TextEditingController controller,
    required IconData icon,
    bool isPassword = false,
    bool isConfirmPassword = false,
  }) {
    final obscure = isPassword
        ? !isPasswordVisible
        : isConfirmPassword
        ? !isConfirmPasswordVisible
        : false;

    return TextField(
      controller: controller,
      obscureText: obscure,
      style: const TextStyle(
        color: AppColors.white,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(
          color: AppColors.secondaryText,
        ),

        prefixIcon: Icon(
          icon,
          color: AppColors.secondaryText,
        ),

        suffixIcon: isPassword || isConfirmPassword
            ? IconButton(
          icon: Icon(
            obscure
                ? Icons.visibility_off
                : Icons.visibility,
            color: AppColors.secondaryText,
          ),
          onPressed: () {
            setState(() {
              if (isPassword) {
                isPasswordVisible = !isPasswordVisible;
              } else {
                isConfirmPasswordVisible =
                !isConfirmPasswordVisible;
              }
            });
          },
        )
            : null,

        filled: true,
        fillColor: AppColors.card,

        // Normal Border
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),

        // Enabled Border
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),

        // Focused Green Border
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

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),

              const Center(
                child: Icon(
                  Icons.restaurant,
                  color: AppColors.primary,
                  size: 60,
                ),
              ),

              const SizedBox(height: 15),

              const Center(
                child: Text(
                  'Join Meal Manager',
                  style: TextStyle(
                    color: AppColors.white,
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              const SizedBox(height: 5),

              const Center(
                child: Text(
                  'Create your account to get started',
                  style: TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 14,
                  ),
                ),
              ),

              const SizedBox(height: 17),

              const Text(
                'Full Name',
                style: TextStyle(color: AppColors.primary),
              ),

              const SizedBox(height: 8),

              customTextField(
                hint: 'Enter your full name',
                controller: nameController,
                icon: Icons.person_outline,
              ),

              const SizedBox(height: 12),

              const Text(
                'Email Address',
                style: TextStyle(color: AppColors.primary),
              ),

              const SizedBox(height: 8),

              customTextField(
                hint: 'Enter your email',
                controller: emailController,
                icon: Icons.email_outlined,
              ),

              const SizedBox(height: 12),

              const Text(
                'Password',
                style: TextStyle(color: AppColors.primary),
              ),

              const SizedBox(height: 8),

              customTextField(
                hint: 'Create a password',
                controller: passwordController,
                icon: Icons.lock_outline,
                isPassword: true,
              ),

              const SizedBox(height: 12),

              const Text(
                'Confirm Password',
                style: TextStyle(color: AppColors.primary),
              ),

              const SizedBox(height: 10),

              customTextField(
                hint: 'Confirm your password',
                controller: confirmPasswordController,
                icon: Icons.lock_outline,
                isConfirmPassword: true,
              ),

              const SizedBox(height: 30),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: isLoading ? null : register,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: isLoading
                      ? const CircularProgressIndicator(
                    color: Colors.black,
                  )
                      : const Text(
                    'Create Account',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 15),

              Center(
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text.rich(
                    TextSpan(
                      text: 'Already have an account? ',
                      style: TextStyle(
                        color: AppColors.secondaryText,
                      ),
                      children: [
                        TextSpan(
                          text: 'Login',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
