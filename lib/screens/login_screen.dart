import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:skillswap/core/theme/app_colors.dart';
import 'package:skillswap/core/theme/app_text_styles.dart';
import 'package:skillswap/core/widgets/custom_button.dart';
import 'package:skillswap/core/widgets/custom_text_field.dart';
//import 'package:skillswap/screens/my_profile_screen.dart';
import 'package:skillswap/screens/signup_screen.dart';
import 'package:skillswap/core/screens/app_shell.dart';
import 'package:skillswap/services/auth_service.dart';
import 'package:skillswap/services/user_service.dart';
import 'package:skillswap/screens/skills_setup_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  final UserService _userService = UserService();
  final AuthService _authService = AuthService();
  bool _isLoading = false;

  bool _rememberMe = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }


  Future<void> _login() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    // Check that both fields are filled.
    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter your email and password'),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Sign in using Firebase Authentication.
      await _authService.signIn(
        email: email,
        password: password,
      );

      if (!mounted) return;

      // Navigate to the main application.
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const AppShell()),
            (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      String message;

      switch (e.code) {
        case 'user-not-found':
          message = 'No account found with this email.';
          break;
        case 'wrong-password':
          message = 'Incorrect password.';
          break;
        case 'invalid-email':
          message = 'Please enter a valid email address.';
          break;
        case 'invalid-credential':
          message = 'Incorrect email or password.';
          break;
        default:
          message = 'Login failed. Please try again.';
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Something went wrong.')),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }


  Future<void> _loginWithGoogle() async {
    setState(() => _isLoading = true);

    try {
      // 1. Authenticate with Google and Firebase.
      final credential = await _authService.signInWithGoogle();

      // 2. Get the authenticated Firebase user.
      final user = credential.user;

      if (user == null) {
        throw Exception('Google authentication failed.');
      }

      // 3. Check whether this user already has a Firestore profile.
      final isNewUser = await _userService.createUserProfileIfMissing(
        uid: user.uid,
        name: user.displayName ?? 'New User',
        email: user.email ?? '',
      );

      if (!mounted) return;

      // 4. Navigate according to the user's status.
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => isNewUser
              ? const SkillsSetupScreen()
              : const AppShell(),
        ),
            (route) => false,
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Google sign-in failed: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Column(
              children: [
                if (Navigator.canPop(context))
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back),
                    ),
                  ),
                SizedBox(
                  height: 80,
                  width: 80,
                  child: Card(
                    elevation: 4.0,
                    color: AppColors.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Image.asset('assets/images/skill_link_logo.png'),
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    Text('Welcome back!', style: AppTextStyles.heading1),
                    const Icon(
                      Icons.auto_awesome,
                      size: 16,
                      color: AppColors.accent,
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  'Log in to pick up where you left off',
                  style: AppTextStyles.bodyMedium,
                ),
                const SizedBox(height: 25),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      spacing: 16,
                      children: [
                        CustomTextField(
                          label: 'University email',
                          hint: 'name@university.edu',
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          prefixIcon: const Icon(
                            Icons.email_outlined,
                            color: AppColors.primaryDark,
                          ),
                        ),
                        CustomTextField(
                          label: 'Password',
                          hint: 'Enter your password',
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          prefixIcon: const Icon(
                            Icons.lock_outline_rounded,
                            color: AppColors.primaryDark,
                          ),
                          suffixIcon: IconButton(
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            Checkbox(
                              value: _rememberMe,
                              activeColor: AppColors.primary,
                              onChanged: (bool? newValue) => setState(
                                () => _rememberMe = newValue ?? false,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                'Remember this device',
                                style: AppTextStyles.bodyMedium,
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                // TODO: open the reset password flow.
                              },
                              style: TextButton.styleFrom(
                                padding: EdgeInsets.zero,
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: Text(
                                'Forgot password?',
                                style: AppTextStyles.label.copyWith(
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        CustomButton(
                          label: _isLoading ? 'Logging in...' : 'Log In',
                          onPressed: _isLoading ? null : _login,
                          variant: CustomButtonVariant.primary,
                          trailingIcon: _isLoading ? null : Icons.arrow_forward,
                        ),
                        Row(
                          spacing: 12,
                          children: [
                            const Expanded(
                              child: Divider(
                                color: AppColors.border,
                                thickness: 1,
                              ),
                            ),
                            Text(
                              'OR CONTINUE WITH',
                              style: AppTextStyles.caption.copyWith(
                                letterSpacing: 1,
                              ),
                            ),
                            const Expanded(
                              child: Divider(
                                color: AppColors.border,
                                thickness: 1,
                              ),
                            ),
                          ],
                        ),
                        CustomButton(
                          leading: Image.asset(
                            'assets/images/google_logo.png',
                            height: 20,
                          ),
                          label: 'Continue with Google',
                          onPressed: _isLoading ? null : _loginWithGoogle,
                          variant: CustomButtonVariant.secondary,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('New here?', style: AppTextStyles.bodyMedium),
                    TextButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const SignUpScreen()),
                      ),
                      child: Text(
                        'Sign up',
                        style: AppTextStyles.label.copyWith(
                          fontSize: 16,
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
