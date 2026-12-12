import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'firebase_options.dart';
import 'live_camera_screen.dart';
import 'my_recordings_screen.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'ai_camera_practice_screen.dart';
import 'ai_chatbot_screen.dart';Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await GoogleSignIn.instance.initialize();

  runApp(const SkillPilotApp());
}

// --------------------------------------------------
// THEME COLORS (change colors here)
// --------------------------------------------------

class AppColors {
  static const Color primary = Color(0xFF1D4E9E);
  static const Color dark = Color(0xFF0B1F44);
  static const Color accent = Color(0xFFFF8A4C);
  static const Color bg = Color(0xFFF5F7FB);
  static const Color text = Color(0xFF111C33);
  static const Color muted = Color(0xFF64748B);
  static const Color soft = Color(0xFFE4ECF9);
  static const Color border = Color(0xFFE2E8F0);
}

// --------------------------------------------------
// CATEGORIES
// --------------------------------------------------

class SkillCategory {
  final String name;
  final String subtitle;
  final String description;
  final IconData icon;
  final Color color;

  const SkillCategory({
    required this.name,
    required this.subtitle,
    required this.description,
    required this.icon,
    required this.color,
  });
}

const List<SkillCategory> skillCategories = [
  SkillCategory(
    name: 'Cooking',
    subtitle: 'Kitchen skills',
    description:
    'Build confidence in the kitchen with guided recipes, food preparation basics, cooking techniques and safe kitchen habits.',
    icon: Icons.restaurant_outlined,
    color: Color(0xFFE8664A),
  ),
  SkillCategory(
    name: 'Gardening',
    subtitle: 'Grow with confidence',
    description:
    'Discover plant care, soil preparation, watering routines, seed growing and ways to keep a healthy garden.',
    icon: Icons.eco_outlined,
    color: Color(0xFF2F8F5B),
  ),
  SkillCategory(
    name: 'Art & Craft',
    subtitle: 'Create something new',
    description:
    'Explore creative projects through drawing, colours, paper craft, design techniques and step-by-step making activities.',
    icon: Icons.palette_outlined,
    color: Color(0xFF8A63C9),
  ),
  SkillCategory(
    name: 'Laboratory',
    subtitle: 'Explore experiments',
    description:
    'Understand laboratory tools, observation, measurement, experiment procedures and essential lab safety concepts.',
    icon: Icons.science_outlined,
    color: Color(0xFF2E86B8),
  ),
  SkillCategory(
    name: 'Study & Academics',
    subtitle: 'Learn and revise',
    description:
    'Organise study topics, revise key concepts, practise questions and strengthen the subjects you want to improve.',
    icon: Icons.menu_book_outlined,
    color: Color(0xFFC98A1E),
  ),
];

// --------------------------------------------------
// GOOGLE SIGN-IN
// --------------------------------------------------

Future<UserCredential> authenticateWithGoogle() async {
  final GoogleSignInAccount googleUser =
  await GoogleSignIn.instance.authenticate();
  final GoogleSignInAuthentication googleAuth = googleUser.authentication;

  final String? idToken = googleAuth.idToken;
  if (idToken == null) {
    throw FirebaseAuthException(
      code: 'missing-google-id-token',
      message: 'Google did not return an ID token. Check Firebase configuration.',
    );
  }

  final OAuthCredential credential =
  GoogleAuthProvider.credential(idToken: idToken);
  return FirebaseAuth.instance.signInWithCredential(credential);
}

// --------------------------------------------------
// APP
// --------------------------------------------------

class SkillPilotApp extends StatelessWidget {
  const SkillPilotApp({super.key});

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(30),
    );

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SkillPilot AI',
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Roboto',
        scaffoldBackgroundColor: AppColors.bg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          primary: AppColors.primary,
        ),
        navigationBarTheme: NavigationBarThemeData(
          iconTheme: WidgetStateProperty.resolveWith(
                (states) => IconThemeData(
              color: states.contains(WidgetState.selected)
                  ? Colors.white
                  : AppColors.muted,
            ),
          ),
          labelTextStyle: WidgetStateProperty.resolveWith(
                (states) => TextStyle(
              fontSize: 12,
              fontWeight: states.contains(WidgetState.selected)
                  ? FontWeight.w800
                  : FontWeight.w500,
              color: states.contains(WidgetState.selected)
                  ? AppColors.dark
                  : AppColors.muted,
            ),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(54),
            shape: shape,
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(54),
            foregroundColor: AppColors.text,
            backgroundColor: Colors.white,
            side: const BorderSide(color: AppColors.border),
            shape: shape,
          ),
        ),
      ),
      home: const SplashScreen(),
    );
  }
}

// --------------------------------------------------
// SPLASH SCREEN
// --------------------------------------------------

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fade;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _fade = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeIn,
    );

    _scale = Tween<double>(
      begin: 0.7,
      end: 1,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutBack,
      ),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _getStarted() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => const LoginScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const navy = Color(0xFF0B1F44);
    const primary = Color(0xFF1D4E9E);
    const orange = Color(0xFFFF8A4C);

    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFF07152F),
              navy,
              primary,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: -90,
              right: -75,
              child: Container(
                height: 260,
                width: 260,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withAlpha(12),
                ),
              ),
            ),
            Positioned(
              bottom: -100,
              left: -80,
              child: Container(
                height: 280,
                width: 280,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: orange.withAlpha(20),
                ),
              ),
            ),

            SafeArea(
              child: FadeTransition(
                opacity: _fade,
                child: Column(
                  children: [
                    const Spacer(flex: 2),

                    ScaleTransition(
                      scale: _scale,
                      child: Container(
                        height: 125,
                        width: 125,
                        decoration: BoxDecoration(
                          color: Colors.white.withAlpha(20),
                          borderRadius: BorderRadius.circular(36),
                          border: Border.all(
                            color: Colors.white.withAlpha(55),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withAlpha(40),
                              blurRadius: 30,
                              offset: const Offset(0, 12),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.psychology_alt_rounded,
                          color: Colors.white,
                          size: 76,
                        ),
                      ),
                    ),

                    const SizedBox(height: 35),

                    const Text(
                      'STUDY BY',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 5,
                      ),
                    ),

                    const SizedBox(height: 5),

                    const Text(
                      'CORTEX',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 43,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 3,
                      ),
                    ),

                    const SizedBox(height: 17),

                    Container(
                      height: 3,
                      width: 55,
                      decoration: BoxDecoration(
                        color: orange,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),

                    const SizedBox(height: 18),

                    const Text(
                      'SkillPilot AI',
                      style: TextStyle(
                        color: Color(0xFFFFA66B),
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                      ),
                    ),

                    const SizedBox(height: 10),

                    const Text(
                      'Learn Skills. Practice. Improve.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                        letterSpacing: 0.4,
                      ),
                    ),

                    const Spacer(flex: 2),

                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 28,
                      ),
                      child: SizedBox(
                        width: double.infinity,
                        height: 58,
                        child: ElevatedButton(
                          onPressed: _getStarted,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: navy,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(17),
                            ),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Get Started',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(width: 10),
                              Icon(Icons.arrow_forward_rounded),
                            ],
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 30),

                    const Text(
                      'POWERED BY CORTEX',
                      style: TextStyle(
                        color: Colors.white54,
                        fontSize: 10,
                        letterSpacing: 2,
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


// --------------------------------------------------
// SHARED AUTH WIDGETS
// --------------------------------------------------

class AuthLayout extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<Widget> children;

  const AuthLayout({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.dark,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 24, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const BackButton(color: Colors.white),
                  Padding(
                    padding: const EdgeInsets.only(left: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 29,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          subtitle,
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: AppColors.bg,
                  borderRadius:
                  BorderRadius.vertical(top: Radius.circular(34)),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 30, 24, 30),
                  child: Column(children: children),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

InputDecoration inputDecoration(String label, IconData icon) {
  OutlineInputBorder border(Color color, [double width = 1]) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  return InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon, color: AppColors.primary),
    filled: true,
    fillColor: Colors.white,
    border: border(AppColors.border),
    enabledBorder: border(AppColors.border),
    focusedBorder: border(AppColors.primary, 1.6),
  );
}

Widget buttonLoader() {
  return const SizedBox(
    height: 23,
    width: 23,
    child: CircularProgressIndicator(strokeWidth: 2.5),
  );
}

Widget orDivider() {
  return const Padding(
    padding: EdgeInsets.symmetric(vertical: 18),
    child: Row(
      children: [
        Expanded(child: Divider(color: AppColors.border)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 12),
          child: Text('OR',
              style: TextStyle(color: AppColors.muted, fontSize: 11)),
        ),
        Expanded(child: Divider(color: AppColors.border)),
      ],
    ),
  );
}

Widget googleSignInButton({
  required bool isLoading,
  required VoidCallback onPressed,
}) {
  return OutlinedButton(
    onPressed: isLoading ? null : onPressed,
    child: const Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'G',
          style: TextStyle(
            color: Color(0xFF4285F4),
            fontSize: 21,
            fontWeight: FontWeight.w900,
          ),
        ),
        SizedBox(width: 12),
        Text('Continue with Google',
            style: TextStyle(fontWeight: FontWeight.w700)),
      ],
    ),
  );
}

// --------------------------------------------------
// LOGIN SCREEN
// --------------------------------------------------

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool hidePassword = true;
  bool isLoading = false;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  void showMessage(String message, {bool success = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: success ? Colors.green : null,
      ),
    );
  }

  Future<void> login() async {
    final email = emailController.text.trim();
    final password = passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      showMessage('Please enter email and password.');
      return;
    }

    setState(() => isLoading = true);

    try {
      final credential =
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = credential.user;

      if (user != null) {
        await user.reload();

        final currentUser = FirebaseAuth.instance.currentUser;

        if (currentUser != null && !currentUser.emailVerified) {
          await FirebaseAuth.instance.signOut();
          if (!mounted) return;
          showMessage('Please verify your email before logging in.');
          return;
        }

        if (!mounted) return;

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      }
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
        case 'invalid-credential':
          message = 'Incorrect email or password.';
          break;
        case 'invalid-email':
          message = 'Please enter a valid email.';
          break;
        case 'user-disabled':
          message = 'This account has been disabled.';
          break;
        case 'too-many-requests':
          message = 'Too many attempts. Try again later.';
          break;
        case 'network-request-failed':
          message = 'Please check your internet connection.';
          break;
        default:
          message = 'Login failed. Please try again.';
      }

      showMessage(message);
    } catch (e) {
      if (!mounted) return;
      showMessage('Something went wrong. Please try again.');
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> loginWithGoogle() async {
    if (isLoading) return;
    setState(() => isLoading = true);
    try {
      await authenticateWithGoogle();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const HomeScreen()),
            (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      showMessage(e.code == 'account-exists-with-different-credential'
          ? 'This email is already registered using another sign-in method.'
          : 'Google sign-in failed. Please try again.');
    } catch (e) {
      if (!mounted) return;
      showMessage('Google sign-in was cancelled or could not be completed.');
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  // Guest mode: opens the app without an account.
  Future<void> continueAsGuest() async {
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const HomeScreen()),
          (route) => false,
    );
  }

  Future<void> resetPassword() async {
    final email = emailController.text.trim();

    if (email.isEmpty) {
      showMessage('Please enter your email address first.');
      return;
    }

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (!mounted) return;
      showMessage(
        'Password reset email sent. Please check your inbox.',
        success: true,
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      String message = 'Unable to send reset email.';

      if (e.code == 'invalid-email') {
        message = 'Please enter a valid email address.';
      } else if (e.code == 'user-not-found') {
        message = 'No account found with this email.';
      } else if (e.code == 'network-request-failed') {
        message = 'Please check your internet connection.';
      }

      showMessage(message);
    } catch (e) {
      if (!mounted) return;
      showMessage('Something went wrong. Please try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      title: 'Welcome Back!',
      subtitle: 'Sign in to continue your learning journey.',
      children: [
        TextField(
          controller: emailController,
          keyboardType: TextInputType.emailAddress,
          decoration:
          inputDecoration('Email Address', Icons.email_outlined),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: passwordController,
          obscureText: hidePassword,
          decoration:
          inputDecoration('Password', Icons.lock_outline).copyWith(
            suffixIcon: IconButton(
              icon: Icon(
                  hidePassword ? Icons.visibility_off : Icons.visibility),
              onPressed: () => setState(() => hidePassword = !hidePassword),
            ),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: isLoading ? null : resetPassword,
            child: const Text('Forgot Password?'),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: isLoading ? null : login,
          child: isLoading ? buttonLoader() : const Text('Login'),
        ),
        orDivider(),
        googleSignInButton(isLoading: isLoading, onPressed: loginWithGoogle),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: isLoading ? null : continueAsGuest,
          icon: const Icon(Icons.person_outline_rounded),
          label: const Text('Continue as Guest',
              style: TextStyle(fontWeight: FontWeight.w700)),
        ),
        const SizedBox(height: 18),
        TextButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const SignUpScreen()),
          ),
          child: const Text('New to SkillPilot AI? Create an Account'),
        ),
      ],
    );
  }
}

// --------------------------------------------------
// SIGN UP SCREEN
// --------------------------------------------------

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  bool hidePassword = true;
  bool hideConfirmPassword = true;
  bool isLoading = false;

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  void showMessage(String message, {bool success = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: success ? Colors.green : null,
      ),
    );
  }

  Future<void> createAccount() async {
    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text;
    final confirmPassword = confirmPasswordController.text;

    if (name.isEmpty ||
        email.isEmpty ||
        password.isEmpty ||
        confirmPassword.isEmpty) {
      showMessage('Please fill all fields.');
      return;
    }

    if (!RegExp(r'^[^@]+@[^@]+\.[^@]+$').hasMatch(email)) {
      showMessage('Please enter a valid email address.');
      return;
    }

    if (password.length < 6) {
      showMessage('Password must be at least 6 characters.');
      return;
    }

    if (password != confirmPassword) {
      showMessage('Passwords do not match.');
      return;
    }

    setState(() => isLoading = true);

    bool accountCreated = false;
    bool verificationSent = false;

    try {
      final credential =
      await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = credential.user;

      if (user != null) {
        await user.updateDisplayName(name);
        accountCreated = true;

        try {
          await user.sendEmailVerification();
          verificationSent = true;
        } catch (e) {
          verificationSent = false;
        }
      }

      await FirebaseAuth.instance.signOut();

      if (!mounted) return;

      showMessage(
        verificationSent
            ? 'Account created! Please verify your email before login.'
            : 'Account created, but verification email could not be sent. '
            'You can request verification again later.',
        success: true,
      );

      Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      String message;

      switch (e.code) {
        case 'email-already-in-use':
          message = 'This email is already registered.';
          break;
        case 'invalid-email':
          message = 'Please enter a valid email address.';
          break;
        case 'weak-password':
          message = 'Your password is too weak.';
          break;
        case 'operation-not-allowed':
          message = 'Email/Password sign-up is not enabled.';
          break;
        case 'network-request-failed':
          message = 'Please check your internet connection.';
          break;
        case 'too-many-requests':
          message = 'Too many attempts. Please try again later.';
          break;
        default:
          message = accountCreated
              ? 'Account created, but an additional step failed.'
              : 'Account creation failed. Please try again.';
      }

      showMessage(message);
    } catch (e) {
      if (!mounted) return;
      showMessage(
        accountCreated
            ? 'Account created, but an additional step failed.'
            : 'Something went wrong. Please try again.',
      );
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> signupWithGoogle() async {
    if (isLoading) return;
    setState(() => isLoading = true);
    try {
      await authenticateWithGoogle();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const HomeScreen()),
            (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      showMessage(e.code == 'account-exists-with-different-credential'
          ? 'This email is already registered using another sign-in method.'
          : 'Google sign-up failed. Please try again.');
    } catch (e) {
      if (!mounted) return;
      showMessage('Google sign-up was cancelled or could not be completed.');
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      title: 'Create Account',
      subtitle: 'Start your practical learning journey!',
      children: [
        TextField(
          controller: nameController,
          textCapitalization: TextCapitalization.words,
          decoration: inputDecoration('Full Name', Icons.person_outline),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: emailController,
          keyboardType: TextInputType.emailAddress,
          decoration:
          inputDecoration('Email Address', Icons.email_outlined),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: passwordController,
          obscureText: hidePassword,
          decoration:
          inputDecoration('Password', Icons.lock_outline).copyWith(
            suffixIcon: IconButton(
              icon: Icon(
                  hidePassword ? Icons.visibility_off : Icons.visibility),
              onPressed: () => setState(() => hidePassword = !hidePassword),
            ),
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: confirmPasswordController,
          obscureText: hideConfirmPassword,
          decoration: inputDecoration('Confirm Password', Icons.lock_reset)
              .copyWith(
            suffixIcon: IconButton(
              icon: Icon(hideConfirmPassword
                  ? Icons.visibility_off
                  : Icons.visibility),
              onPressed: () => setState(
                      () => hideConfirmPassword = !hideConfirmPassword),
            ),
          ),
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: isLoading ? null : createAccount,
          child: isLoading ? buttonLoader() : const Text('Create Account'),
        ),
        orDivider(),
        googleSignInButton(isLoading: isLoading, onPressed: signupWithGoogle),
        const SizedBox(height: 14),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Already have an account? Login'),
        ),
      ],
    );
  }
}

// --------------------------------------------------
// HOME SCREEN
// --------------------------------------------------


class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int selectedIndex = 0;

  bool get isGuest => FirebaseAuth.instance.currentUser == null;

  String get userName {
    if (isGuest) return 'Guest';
    final name = FirebaseAuth.instance.currentUser?.displayName;
    return name
        ?.trim()
        .isNotEmpty == true ? name!.trim() : 'Learner';
  }

  String get firstName =>
      userName
          .split(' ')
          .first;

  Future<void> logout() async {
    await FirebaseAuth.instance.signOut();
    await GoogleSignIn.instance.signOut();

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
    );
  }

  void openCategory(SkillCategory category) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CategoryDetailScreen(category: category),
      ),
    );
  }

  void showFeatureMessage(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature will be available in a future update.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      buildHomePage(),
      buildExplorePage(),
      buildProgressPage(),
      buildProfilePage(),
    ];

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: IndexedStack(
          index: selectedIndex,
          children: pages,
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF1D4E9E),
        foregroundColor: Colors.white,
        elevation: 5,
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AIChatbotScreen(onLogout: logout),
            ),
          );
        },
        icon: const Icon(Icons.auto_awesome_rounded),
        label: const Text(
          'Cortex AI',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),      bottomNavigationBar: NavigationBar(
        height: 68,
        selectedIndex: selectedIndex,
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFE8EFFB),
        onDestinationSelected: (index) {
          setState(() => selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded, color: AppColors.primary),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon:
            Icon(Icons.explore_rounded, color: AppColors.primary),
            label: 'Explore',
          ),
          NavigationDestination(
            icon: Icon(Icons.analytics_outlined),
            selectedIcon:
            Icon(Icons.analytics_rounded, color: AppColors.primary),
            label: 'Progress',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon:
            Icon(Icons.person_rounded, color: AppColors.primary),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  // REUSABLE SECTION TITLE

  Widget sectionHeading(String title, String action,
      {VoidCallback? onAction}) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.text,
            ),
          ),
        ),
        if (action.isNotEmpty)
          TextButton(
            onPressed: onAction,
            child: Text(
              action,
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ),
      ],
    );
  }

  // HOME PAGE


  Widget buildHomePage() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 25),
      children: [
        // HEADER
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'STUDY BY CORTEX',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 11,
                      letterSpacing: 2,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Hello, $firstName 👋',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.text,
                      fontSize: 25,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    'Ready to learn something new?',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            InkWell(
              onTap: () => setState(() => selectedIndex = 3),
              borderRadius: BorderRadius.circular(17),
              child: Container(
                height: 49,
                width: 49,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(17),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Icon(
                  Icons.person_rounded,
                  color: AppColors.primary,
                  size: 27,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 25),

        // PREMIUM AI BANNER
        Container(
          height: 195,
          padding: const EdgeInsets.all(21),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color(0xFF0B1F44),
                Color(0xFF1D4E9E),
                Color(0xFF386FC0),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(25),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.20),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned(
                right: -12,
                top: 5,
                child: Icon(
                  Icons.psychology_alt_rounded,
                  size: 125,
                  color: Colors.white.withValues(alpha: 0.10),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.auto_awesome_rounded,
                        color: Color(0xFFFFA66B),
                        size: 20,
                      ),
                      const SizedBox(width: 9),
                      const Text(
                        'AI LEARNING STUDIO',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                          letterSpacing: 1.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  const Text(
                    'Learn. Practice.\nGrow with AI.',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 25,
                      height: 1.25,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 13),
                  SizedBox(
                    height: 39,
                    child: ElevatedButton(
                      onPressed: () => setState(() => selectedIndex = 1),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppColors.dark,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Explore Now',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                          SizedBox(width: 7),
                          Icon(Icons.arrow_forward_rounded, size: 16),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 28),

        sectionHeading(
          'Explore Skills',
          'View all',
          onAction: () => setState(() => selectedIndex = 1),
        ),

        const SizedBox(height: 13),

        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 4,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 13,
            mainAxisSpacing: 13,
            mainAxisExtent: 145,
          ),
          itemBuilder: (context, index) {
            return categoryCard(skillCategories[index]);
          },
        ),

        const SizedBox(height: 14),

        // STUDY SECTION
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color(0xFFEAF1FF),
                Color(0xFFF5F0FF),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFDCE5F5)),
          ),
          child: InkWell(
            onTap: () => openCategory(skillCategories[4]),
            borderRadius: BorderRadius.circular(16),
            child: Row(
              children: [
                Container(
                  height: 55,
                  width: 55,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    skillCategories[4].icon,
                    color: skillCategories[4].color,
                    size: 29,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    skillCategories[4].name,
                    style: const TextStyle(
                      color: AppColors.text,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: AppColors.primary,
                  size: 17,
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 24),

        // BOTTOM BRANDING
        Center(
          child: Column(
            children: [
              Icon(
                Icons.auto_awesome_rounded,
                color: AppColors.primary.withValues(alpha: 0.7),
                size: 22,
              ),
              const SizedBox(height: 7),
              const Text(
                'STUDY BY CORTEX',
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 2,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }


  // CATEGORY GRID CARD

  Widget categoryCard(SkillCategory category) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: () => openCategory(category),
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 39,
                width: 39,
                decoration: BoxDecoration(
                  color: category.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  category.icon,
                  color: category.color,
                  size: 22,
                ),
              ),
              const Spacer(),
              Text(
                category.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.text,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                category.subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // EXPLORE PAGE

  Widget buildExplorePage() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
      children: [
        const Text(
          'Explore',
          style: TextStyle(
            color: AppColors.text,
            fontSize: 26,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          'Discover a skill and start learning.',
          style: TextStyle(color: AppColors.muted, fontSize: 12),
        ),
        const SizedBox(height: 24),
        for (final category in skillCategories)
          categoryListItem(category),
      ],
    );
  }


  Widget categoryListItem(SkillCategory category) {
    return Container(
      margin: const EdgeInsets.only(bottom: 11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppColors.border),
      ),
      child: ListTile(
        onTap: () => openCategory(category),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 5,
        ),
        leading: Container(
          height: 43,
          width: 43,
          decoration: BoxDecoration(
            color: category.color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(
            category.icon,
            color: category.color,
            size: 22,
          ),
        ),
        title: Text(
          category.name,
          style: const TextStyle(
            color: AppColors.text,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
        trailing: const Icon(
          Icons.arrow_forward_ios_rounded,
          color: AppColors.muted,
          size: 15,
        ),
      ),
    );
  }


  // PROGRESS PAGE

  Widget buildProgressPage() {
    return FutureBuilder<List<File>>(
      future: loadPracticeSessions(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final videos = snapshot.data ?? [];

        final categories = videos
            .map((file) =>
        file.parent.path
            .split(Platform.pathSeparator)
            .last)
            .toSet();

        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const SizedBox(height: 8),
            const Text(
              'My Progress',
              style: TextStyle(
                color: AppColors.text,
                fontSize: 26,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 5),
            const Text(
              'Track your practical learning journey.',
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
            const SizedBox(height: 24),

            Row(
              children: [
                Expanded(
                  child: progressStat(
                    'Total Sessions',
                    '${videos.length}',
                    Icons.play_circle_outline,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: progressStat(
                    'Categories',
                    '${categories.length}',
                    Icons.category_outlined,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 25),

            const Text(
              'Practice History',
              style: TextStyle(
                color: AppColors.text,
                fontSize: 19,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 13),

            if (videos.isEmpty)
              const Text(
                'No practice sessions yet. Start learning to build your history!',
                style: TextStyle(color: AppColors.muted),
              )
            else
              ...videos.map((file) {
                final category = file.parent.path
                    .split(Platform.pathSeparator)
                    .last;

                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: ListTile(
                    leading: const Icon(
                      Icons.video_library_outlined,
                      color: AppColors.primary,
                    ),
                    title: Text(
                      category,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    subtitle: Text(
                      file.lastModifiedSync().toString().substring(0, 16),
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 11,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.check_circle,
                      color: Colors.green,
                    ),
                  ),
                );
              }),
          ],
        );
      },
    );
  }

  Future<List<File>> loadPracticeSessions() async {
    final appDir = await getApplicationDocumentsDirectory();

    final recordingsDir = Directory(
      '${appDir.path}/SkillPilotAI/recordings',
    );

    if (!await recordingsDir.exists()) return [];

    final files = await recordingsDir
        .list(recursive: true)
        .where((entity) =>
    entity is File && entity.path.toLowerCase().endsWith('.mp4'))
        .cast<File>()
        .toList();

    files.sort((a, b) =>
        b.lastModifiedSync().compareTo(a.lastModifiedSync()));

    return files;
  }

  Widget progressStat(String title, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary, size: 27),
          const SizedBox(height: 13),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 25,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            title,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  // PROFILE PAGE

  Widget buildProfilePage() {
    final user = FirebaseAuth.instance.currentUser;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const SizedBox(height: 12),
        const Text(
          'My Profile',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w900,
            color: AppColors.text,
          ),
        ),
        const SizedBox(height: 22),

        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              CircleAvatar(
                radius: 38,
                backgroundColor: AppColors.soft,
                child: const Icon(
                  Icons.person_rounded,
                  size: 42,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                user?.displayName ?? userName,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                user?.email ?? 'Guest Account',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 25),
        profileSectionTitle('ACCOUNT'),

        profileOption(
          icon: Icons.person_outline_rounded,
          title: 'Account Information',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const AccountInformationScreen(),
              ),
            );
          },
        ),

        profileOption(
          icon: Icons.video_library_outlined,
          title: 'My Recordings',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const MyRecordingsScreen(),
              ),
            );
          },
        ),

        const SizedBox(height: 24),
        profileSectionTitle('PREFERENCES'),

        profileOption(
          icon: Icons.notifications_none_rounded,
          title: 'Notifications',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => NotificationsScreen(),
              ),
            );
          },
        ),

        profileOption(
          icon: Icons.settings_outlined,
          title: 'Settings',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const SettingsScreen(),
              ),
            );
          },
        ),

        const SizedBox(height: 24),

        profileOption(
          icon: Icons.logout_rounded,
          title: 'Logout',
          color: Colors.red,
          showArrow: false,
          onTap: logout,
        ),
      ],
    );
  }

  Widget profileSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: AppColors.muted,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget profileOption({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color color = AppColors.primary,
    bool showArrow = true,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AppColors.border),
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 4,
        ),
        leading: Icon(icon, color: color, size: 23),
        title: Text(
          title,
          style: TextStyle(
            color: color == Colors.red ? Colors.red : AppColors.text,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
        trailing: showArrow
            ? const Icon(
          Icons.chevron_right_rounded,
          color: AppColors.muted,
        )
            : null,
      ),
    );
  }
}


class AccountInformationScreen extends StatelessWidget {
  const AccountInformationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Account Information'),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.text,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const CircleAvatar(
            radius: 40,
            child: Icon(Icons.person, size: 40),
          ),
          const SizedBox(height: 20),
          Center(
            child: Text(
              user?.displayName ?? 'Learner',
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 20),
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: const Text('Full Name'),
            subtitle: Text(user?.displayName ?? 'Not available'),
          ),
          ListTile(
            leading: const Icon(Icons.email_outlined),
            title: const Text('Email Address'),
            subtitle: Text(user?.email ?? 'Not available'),
          ),
          ListTile(
            leading: const Icon(Icons.verified_user_outlined),
            title: const Text('Email Verification'),
            subtitle: Text(
              user?.emailVerified == true ? 'Verified' : 'Not verified',
            ),
          ),
        ],
      ),
    );
  }
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool practiceReminders = true;
  bool learningTips = true;
  bool progressUpdates = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.text,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Notification Preferences',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
          SwitchListTile(
            title: const Text('Practice Reminders'),
            value: practiceReminders,
            onChanged: (value) {
              setState(() => practiceReminders = value);
            },
          ),
          SwitchListTile(
            title: const Text('Learning Tips'),
            value: learningTips,
            onChanged: (value) {
              setState(() => learningTips = value);
            },
          ),
          SwitchListTile(
            title: const Text('Progress Updates'),
            value: progressUpdates,
            onChanged: (value) {
              setState(() => progressUpdates = value);
            },
          ),
          const SizedBox(height: 25),
          const Text(
            'About SkillPilot AI',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
          const ListTile(
            leading: Icon(Icons.psychology_alt_rounded),
            title: Text('SkillPilot AI'),
            subtitle: Text('Learn Skills. Practice. Improve.'),
            trailing: Text('v1.0.0'),
          ),
        ],
      ),
    );
  }
}



class CategoryDetailScreen extends StatelessWidget {
  final SkillCategory category;

  const CategoryDetailScreen({
    super.key,
    required this.category,
  });

  Color get categoryColor {
    final name = category.name.toLowerCase();

    if (name.contains('cooking')) {
      return const Color(0xFFE97861);
    } else if (name.contains('gardening')) {
      return const Color(0xFF58A77D);
    } else if (name.contains('art')) {
      return const Color(0xFF9674C6);
    } else if (name.contains('laboratory')) {
      return const Color(0xFF48A5BA);
    } else {
      return const Color(0xFFC69A36);
    }
  }

  IconData get categoryIcon {
    final name = category.name.toLowerCase();

    if (name.contains('cooking')) {
      return Icons.restaurant_rounded;
    } else if (name.contains('gardening')) {
      return Icons.eco_rounded;
    } else if (name.contains('art')) {
      return Icons.palette_rounded;
    } else if (name.contains('laboratory')) {
      return Icons.science_rounded;
    } else {
      return Icons.menu_book_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color accent = categoryColor;
    const Color darkText = Color(0xFF17233D);

    final bool isStudy =
    category.name.toLowerCase().contains('study');

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: Text(category.name),
        backgroundColor: Colors.white,
        foregroundColor: darkText,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // CATEGORY HEADER
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(23),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    accent.withOpacity(0.30),
                    accent.withOpacity(0.12),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: accent.withOpacity(0.25),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(17),
                    ),
                    child: Icon(
                      categoryIcon,
                      size: 35,
                      color: accent,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    category.name,
                    style: const TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.bold,
                      color: darkText,
                    ),
                  ),
                  const SizedBox(height: 9),
                  Text(
                    category.description,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: Color(0xFF515B70),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.8),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: const Text(
                      'LEARN  •  PRACTICE  •  IMPROVE',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                        color: darkText,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 30),

            const Text(
              'Learning Activities',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
                color: darkText,
              ),
            ),

            const SizedBox(height: 6),

            const Text(
              'Choose how you want to learn today.',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.muted,
              ),
            ),

            const SizedBox(height: 19),
            if (!isStudy) ...[
              _activityCard(
                icon: Icons.smart_toy_rounded,
                title: 'AI Practice',
                subtitle: 'Practice with camera and get ready for AI feedback',
                accent: const Color(0xFF1D4E9E),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AICameraPracticeScreen(
                        categoryName: category.name,
                      ),
                    ),
                  );
                },
              ),
            ],
            if (isStudy) ...[
              _activityCard(
                icon: Icons.note_alt_rounded,
                title: 'Study Notes',
                subtitle: 'Create, organize and save your study notes',
                accent: accent,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const StudyNotesScreen(),
                    ),
                  );
                },
              ),

              _activityCard(
                icon: Icons.quiz_rounded,
                title: 'Quiz & Self Assessment',
                subtitle: 'Test your knowledge with MCQs',
                accent: const Color(0xFF1D4E9E),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const StudyQuizScreen(),
                    ),
                  );
                },
              ),

              _activityCard(
                icon: Icons.menu_book_rounded,
                title: 'Learning Resources',
                subtitle: 'Explore programming and study materials',
                accent: const Color(0xFF58A77D),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const LearningResourcesScreen(),
                    ),
                  );
                },
              ),

              _activityCard(
                icon: Icons.analytics_rounded,
                title: 'Study Progress',
                subtitle: 'Track your notes, quiz scores and completed lessons',
                accent: const Color(0xFF1D4E9E),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const StudyProgressScreen(),
                    ),
                  );
                },
              ),
            ] else ...[
              _activityCard(
                icon: Icons.video_library_rounded,
                title: 'My Recordings',
                subtitle: 'Watch your saved practice videos',
                accent: accent,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const MyRecordingsScreen(),
                    ),
                  );
                },
              ),

              _activityCard(
                icon: Icons.cloud_upload_rounded,
                title: 'Upload Practice Video',
                subtitle: 'Select a video from your phone',
                accent: accent,
                onTap: () async {
                  try {
                    final result = await FilePicker.pickFiles(
                      type: FileType.video,
                    );

                    if (result.isEmpty) return;

                    final selectedVideo = result.first;

                    if (selectedVideo.path == null) {
                      throw Exception('Video file path not found.');
                    }

                    final appDirectory =
                    await getApplicationDocumentsDirectory();

                    final recordingsDirectory = Directory(
                      '${appDirectory.path}/SkillPilotAI/recordings/${category.name}',
                    );

                    if (!await recordingsDirectory.exists()) {
                      await recordingsDirectory.create(
                        recursive: true,
                      );
                    }

                    final fileName = selectedVideo.name.replaceAll(
                      RegExp(r'[<>:"/\\|?*]'),
                      '_',
                    );

                    final destinationPath =
                        '${recordingsDirectory.path}/uploaded_${DateTime.now().millisecondsSinceEpoch}_$fileName';

                    await File(selectedVideo.path!).copy(
                      destinationPath,
                    );

                    if (!context.mounted) return;

                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Video uploaded successfully!'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  } catch (e) {
                    if (!context.mounted) return;

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Upload failed: $e'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                },
              ),
            ],

            const SizedBox(height: 15),
          ],
        ),
      ),
    );
  }

  // REUSABLE ACTIVITY CARD
  Widget _activityCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color accent,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: const Color(0xFFE8EAF0),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 17,
          vertical: 12,
        ),
        leading: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: accent.withOpacity(0.18),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            icon,
            color: const Color(0xFF17233D),
            size: 25,
          ),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: Color(0xFF17233D),
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(
            subtitle,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.muted,
            ),
          ),
        ),
        trailing: const Icon(
          Icons.arrow_forward_ios_rounded,
          size: 16,
          color: Color(0xFF64748B),
        ),
        onTap: onTap,
      ),
    );
  }
}



class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Notifications'),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.text,
        elevation: 0,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.notifications_none_rounded,
              size: 75,
              color: AppColors.muted,
            ),
            const SizedBox(height: 16),
            const Text(
              'No Notifications Yet',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Your learning updates will appear here.',
              style: TextStyle(color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class StudyNotesScreen extends StatefulWidget {
  const StudyNotesScreen({super.key});

  @override
  State<StudyNotesScreen> createState() => _StudyNotesScreenState();
}

class _StudyNotesScreenState extends State<StudyNotesScreen> {
  static const String notesKey = 'skillpilot_study_notes_v1';

  List<Map<String, dynamic>> notes = [];
  bool isLoading = true;

  final Color studyColor = const Color(0xFFC69A36);

  @override
  void initState() {
    super.initState();
    loadNotes();
  }

  Future<void> loadNotes() async {
    final prefs = await SharedPreferences.getInstance();
    final savedNotes = prefs.getString(notesKey);

    if (savedNotes != null) {
      final List decoded = jsonDecode(savedNotes);
      notes = decoded
          .map((note) => Map<String, dynamic>.from(note))
          .toList();
    }

    if (mounted) {
      setState(() => isLoading = false);
    }
  }

  Future<void> saveNotes() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(notesKey, jsonEncode(notes));
  }

  Future<void> addNote() async {
    final subjectController = TextEditingController();
    final titleController = TextEditingController();
    final contentController = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Create Study Note'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: subjectController,
                  decoration: const InputDecoration(
                    labelText: 'Subject',
                    hintText: 'e.g. Operating System',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(
                    labelText: 'Note Title',
                    hintText: 'e.g. Process Management',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: contentController,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: 'Write Your Notes',
                    alignLabelWithHint: true,
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (subjectController.text.trim().isEmpty ||
                    titleController.text.trim().isEmpty ||
                    contentController.text.trim().isEmpty) {
                  return;
                }
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Save Note'),
            ),
          ],
        );
      },
    );

    if (result == true) {
      notes.insert(0, {
        'subject': subjectController.text.trim(),
        'title': titleController.text.trim(),
        'content': contentController.text.trim(),
        'createdAt': DateTime.now().toIso8601String(),
      });

      await saveNotes();

      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Note saved successfully!')),
        );
      }
    }

    subjectController.dispose();
    titleController.dispose();
    contentController.dispose();
  }

  void viewNote(Map<String, dynamic> note) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(note['title'] ?? 'Study Note'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                note['subject'] ?? '',
                style: TextStyle(
                  color: studyColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Text(note['content'] ?? ''),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> deleteNote(int index) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Note?'),
        content: const Text('Are you sure you want to delete this note?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() => notes.removeAt(index));
      await saveNotes();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text(
          'Study Notes',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF0B1F44),
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: addNote,
        backgroundColor: studyColor,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add Note'),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : notes.isEmpty
          ? Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.menu_book_rounded,
                size: 70,
                color: studyColor,
              ),
              const SizedBox(height: 16),
              const Text(
                'No Study Notes Yet',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF111C33),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Create your first note and keep your study material organized.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF64748B)),
              ),
            ],
          ),
        ),
      )
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: notes.length,
        itemBuilder: (context, index) {
          final note = notes[index];

          return Card(
            color: Colors.white,
            elevation: 1,
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),
              leading: CircleAvatar(
                backgroundColor: studyColor.withAlpha(35),
                child: Icon(
                  Icons.description_rounded,
                  color: studyColor,
                ),
              ),
              title: Text(
                note['title'] ?? '',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF111C33),
                ),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(note['subject'] ?? ''),
              ),
              onTap: () => viewNote(note),
              trailing: IconButton(
                icon: const Icon(
                  Icons.delete_outline,
                  color: Colors.redAccent,
                ),
                onPressed: () => deleteNote(index),
              ),
            ),
          );
        },
      ),
    );
  }
}

class StudyQuizScreen extends StatefulWidget {
  const StudyQuizScreen({super.key});

  @override
  State<StudyQuizScreen> createState() =>
      _StudyQuizScreenState();
}

class LearningResourcesScreen extends StatelessWidget {
  const LearningResourcesScreen({super.key});

  static const Color primary = Color(0xFF1D4E9E);

  final List<Map<String, dynamic>> resources = const [
    {
      'category': 'Programming',
      'icon': Icons.code_rounded,
      'color': Color(0xFF1D4E9E),
      'topics': [
        'C++ Programming Basics',
        'Java Fundamentals',
        'Python for Beginners',
        'Object-Oriented Programming',
      ],
    },
    {
      'category': 'Computer Science',
      'icon': Icons.computer_rounded,
      'color': Color(0xFF58A77D),
      'topics': [
        'Data Structures',
        'Operating Systems',
        'Database Management Systems',
        'Computer Networks',
      ],
    },
    {
      'category': 'Study Skills',
      'icon': Icons.school_rounded,
      'color': Color(0xFF9674C6),
      'topics': [
        'Exam Preparation',
        'Time Management',
        'Effective Note Taking',
        'Study Techniques',
      ],
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text('Learning Resources'),
        backgroundColor: primary,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF1D4E9E), Color(0xFF4169B2)],
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.menu_book_rounded,
                    color: Colors.white, size: 35),
                SizedBox(height: 12),
                Text(
                  'Explore & Learn',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Explore useful topics and improve your knowledge.',
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          for (final resource in resources) ...[
            Text(
              resource['category'] as String,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF111C33),
              ),
            ),
            const SizedBox(height: 10),
            for (final topic in resource['topics'] as List<String>)
              Card(
                color: Colors.white,
                elevation: 1,
                margin: const EdgeInsets.only(bottom: 9),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor:
                    (resource['color'] as Color).withAlpha(30),
                    child: Icon(
                      resource['icon'] as IconData,
                      color: resource['color'] as Color,
                    ),
                  ),
                  title: Text(
                    topic,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),

                  trailing: const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 16,
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => LearningLessonScreen(
                          topic: topic,
                          category: resource['category'] as String,
                        ),
                      ),
                    );
                  },
                ),
              ),
            const SizedBox(height: 16),
          ],
        ],
      ),
    );
  }
}

class LearningLessonScreen extends StatelessWidget {
  final String topic;
  final String category;

  const LearningLessonScreen({
    super.key,
    required this.topic,
    required this.category,
  });


  static const Color primary = Color(0xFF1D4E9E);

  Map<String, dynamic> get lesson {
    final t = topic.toLowerCase();

    if (t.contains('c++')) {
      return {
        'intro': 'C++ is a programming language used to create software, games and applications.',
        'concepts': [
          'Variables store information.',
          'Data types define the kind of values.',
          'Conditions help make decisions.',
          'Loops repeat instructions.',
          'Functions organize reusable code.',
        ],
        'example': 'int age = 20;\ncout << age;',
        'summary': 'C++ helps programmers write structured and efficient programs.',
      };
    }

    if (t.contains('java')) {
      return {
        'intro': 'Java is an object-oriented programming language used in many software applications.',
        'concepts': [
          'Classes define objects.',
          'Objects represent real-world entities.',
          'Methods perform tasks.',
          'Variables store data.',
          'Inheritance supports code reuse.',
        ],
        'example': 'int age = 20;\nSystem.out.println(age);',
        'summary': 'Java is widely used for application and software development.',
      };
    }

    if (t.contains('python')) {
      return {
        'intro': 'Python is a beginner-friendly programming language used in AI, automation and data science.',
        'concepts': [
          'Variables store values.',
          'Lists store multiple items.',
          'If statements make decisions.',
          'Loops repeat tasks.',
          'Functions organize code.',
        ],
        'example': 'name = "Student"\nprint(name)',
        'summary': 'Python is popular because its syntax is simple and readable.',
      };
    }

    if (t.contains('object-oriented')) {
      return {
        'intro': 'Object-Oriented Programming organizes software around classes and objects.',
        'concepts': [
          'Encapsulation protects data.',
          'Inheritance allows code reuse.',
          'Polymorphism supports different behaviors.',
          'Abstraction hides unnecessary details.',
        ],
        'example': 'class Student {\n  String name;\n}',
        'summary': 'OOP makes large programs easier to organize and maintain.',
      };
    }

    if (t.contains('data structures')) {
      return {
        'intro': 'Data structures organize and store data so that it can be accessed efficiently.',
        'concepts': [
          'Arrays store elements in indexed positions.',
          'Linked lists connect nodes.',
          'Stacks follow LIFO.',
          'Queues follow FIFO.',
          'Trees represent hierarchical data.',
        ],
        'example': 'int numbers[3] = {10, 20, 30};',
        'summary': 'Choosing the right data structure improves program efficiency.',
      };
    }

    if (t.contains('operating systems')) {
      return {
        'intro': 'An Operating System manages computer hardware and software resources.',
        'concepts': [
          'Process management handles running programs.',
          'Memory management allocates RAM.',
          'File management organizes data.',
          'Scheduling decides which process runs.',
          'Security protects system resources.',
        ],
        'example': 'Examples: Windows, Linux and macOS.',
        'summary': 'An operating system provides an interface between users and computer hardware.',
      };
    }

    if (t.contains('database')) {
      return {
        'intro': 'A Database Management System stores, organizes and retrieves information.',
        'concepts': [
          'Tables store related information.',
          'Rows represent records.',
          'Columns represent attributes.',
          'Primary keys identify records.',
          'SQL is used to manage relational databases.',
        ],
        'example': 'SELECT * FROM Students;',
        'summary': 'DBMS helps manage data accurately and efficiently.',
      };
    }

    if (t.contains('networks')) {
      return {
        'intro': 'Computer networks connect devices so they can exchange information.',
        'concepts': [
          'LAN covers a small area.',
          'WAN covers large geographical areas.',
          'IP addresses identify devices.',
          'Routers forward network traffic.',
          'Protocols define communication rules.',
        ],
        'example': 'Examples: LAN, WAN and the Internet.',
        'summary': 'Networks enable communication and resource sharing.',
      };
    }

    if (t.contains('exam')) {
      return {
        'intro': 'Exam preparation helps students revise topics and perform confidently.',
        'concepts': [
          'Create a realistic study timetable.',
          'Review lecture notes regularly.',
          'Practice past papers.',
          'Test yourself with quizzes.',
          'Get enough rest before exams.',
        ],
        'example': 'Study 40 minutes, then take a 10-minute break.',
        'summary': 'Regular revision and practice improve exam preparation.',
      };
    }

    if (t.contains('time management')) {
      return {
        'intro': 'Time management means planning and controlling how you use your time.',
        'concepts': [
          'Set clear goals.',
          'Prioritize important tasks.',
          'Create a daily schedule.',
          'Avoid unnecessary distractions.',
          'Review your progress.',
        ],
        'example': 'Complete the most important assignment before less urgent tasks.',
        'summary': 'Good time management improves productivity and reduces stress.',
      };
    }

    if (t.contains('note')) {
      return {
        'intro': 'Effective note-taking helps students record and understand important information.',
        'concepts': [
          'Write important ideas in your own words.',
          'Use headings and subheadings.',
          'Highlight key terms.',
          'Add examples.',
          'Review notes after class.',
        ],
        'example': 'Topic: Operating System\nKey point: Manages computer resources.',
        'summary': 'Organized notes make revision easier.',
      };
    }

    if (t.contains('study techniques')) {
      return {
        'intro': 'Study techniques are methods that help learners understand and remember information.',
        'concepts': [
          'Active recall tests your memory.',
          'Spaced repetition improves retention.',
          'Practice questions check understanding.',
          'Short study sessions improve focus.',
          'Teaching others strengthens learning.',
        ],
        'example': 'Revise a topic today, tomorrow and again after one week.',
        'summary': 'Effective study methods improve long-term learning.',
      };
    }

    return {
      'intro': '$topic is an important topic in ${category.toLowerCase()}.',
      'concepts': [
        'Understand the basic concepts.',
        'Learn the important terminology.',
        'Study practical examples.',
        'Practice what you have learned.',
        'Review the topic regularly.',
      ],
      'example': 'Start with the basic concepts of $topic.',
      'summary': 'Continue practicing to improve your understanding of $topic.',
    };
  }

  @override
  Widget build(BuildContext context) {
    final data = lesson;
    final concepts = data['concepts'] as List<String>;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text('Lesson Details'),
        backgroundColor: primary,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: primary,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.menu_book_rounded,
                    color: Colors.white, size: 35),
                const SizedBox(height: 12),
                Text(
                  category,
                  style: const TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 5),
                Text(
                  topic,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _sectionTitle('Introduction'),
          _contentCard(Text(data['intro'] as String)),
          const SizedBox(height: 18),
          _sectionTitle('Important Concepts'),
          ...concepts.asMap().entries.map(
                (entry) => Card(
              color: Colors.white,
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: const Color(0xFFE4ECF9),
                  child: Text(
                    '${entry.key + 1}',
                    style: const TextStyle(
                      color: primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                title: Text(entry.value),
              ),
            ),
          ),
          const SizedBox(height: 18),
          _sectionTitle('Example'),
          _contentCard(
            SelectableText(
              data['example'] as String,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 15,
              ),
            ),
          ),
          const SizedBox(height: 18),
          _sectionTitle('Quick Revision'),
          _contentCard(Text(data['summary'] as String)),
          const SizedBox(height: 20),

          ElevatedButton.icon(
            onPressed: () async {
              final prefs = await SharedPreferences.getInstance();

              const String completedKey =
                  'skillpilot_completed_lessons_v1';

              List<String> completedLessons =
                  prefs.getStringList(completedKey) ?? [];

              if (!completedLessons.contains(topic)) {
                completedLessons.add(topic);

                await prefs.setStringList(
                  completedKey,
                  completedLessons,
                );
              }

              if (!context.mounted) return;

              Navigator.pop(context, true);
            },
            icon: const Icon(Icons.check_circle_outline),
            label: const Text('Complete Lesson'),
            style: ElevatedButton.styleFrom(
              backgroundColor: primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.all(15),
            ),
          ),

        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Color(0xFF111C33),
        ),
      ),
    );
  }

  Widget _contentCard(Widget child) {
    return Card(
      color: Colors.white,
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: child,
      ),
    );
  }
}

class _StudyQuizScreenState extends State<StudyQuizScreen> {
  int currentQuestion = 0;
  final Map<int, int> selectedAnswers = {};
  final Color primaryColor = const Color(0xFF1D4E9E);

  final List<Map<String, dynamic>> questions = [
    {
      'question': 'What does CPU stand for?',
      'options': [
        'Central Processing Unit',
        'Computer Personal Unit',
        'Central Program Utility',
        'Control Processing User',
      ],
      'answer': 0,
    },
    {
      'question': 'Which language is used for web page structure?',
      'options': ['Python', 'HTML', 'Java', 'C++'],
      'answer': 1,
    },
    {
      'question': 'Which one is an input device?',
      'options': ['Monitor', 'Printer', 'Keyboard', 'Speaker'],
      'answer': 2,
    },
    {
      'question': 'What does RAM stand for?',
      'options': [
        'Read Access Memory',
        'Random Access Memory',
        'Run All Memory',
        'Ready Application Memory',
      ],
      'answer': 1,
    },
    {
      'question': 'Which symbol is used for comments in Dart?',
      'options': ['//', '<!-- -->', '#', '**'],
      'answer': 0,
    },
  ];


  Future<void> submitQuiz() async {
    if (selectedAnswers.length != questions.length) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please answer all questions first.'),
        ),
      );
      return;
    }

    int score = 0;

    for (int i = 0; i < questions.length; i++) {
      if (selectedAnswers[i] == questions[i]['answer']) {
        score++;
      }
    }

    // Save quiz result permanently
    final prefs = await SharedPreferences.getInstance();

    const String quizHistoryKey = 'skillpilot_quiz_history_v1';

    List<String> quizHistory =
        prefs.getStringList(quizHistoryKey) ?? [];

    final int percentage =
    (score / questions.length * 100).round();

    final Map<String, dynamic> result = {
      'score': score,
      'total': questions.length,
      'percentage': percentage,
      'date': DateTime.now().toIso8601String(),
    };

    quizHistory.add(jsonEncode(result));

    await prefs.setStringList(
      quizHistoryKey,
      quizHistory,
    );

    if (!mounted) return;

    // Show quiz result
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Quiz Completed!'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.emoji_events_rounded,
              size: 65,
              color: Colors.orange.shade600,
            ),
            const SizedBox(height: 12),
            Text(
              '$score / ${questions.length}',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: primaryColor,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Your Score: $percentage%',
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 8),
            Text(
              score >= 4
                  ? 'Excellent work!'
                  : score >= 3
                  ? 'Good effort! Keep practicing.'
                  : 'Keep learning and try again!',
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);

              setState(() {
                currentQuestion = 0;
                selectedAnswers.clear();
              });
            },
            child: const Text('Try Again'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              Navigator.pop(context);
            },
            child: const Text('Finish'),
          ),
        ],
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    final question = questions[currentQuestion];
    final options = question['options'] as List<String>;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text('Quiz & Self Assessment'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Question ${currentQuestion + 1} of ${questions.length}',
              style: TextStyle(
                color: primaryColor,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: (currentQuestion + 1) / questions.length,
              minHeight: 8,
              backgroundColor: Colors.blue.shade100,
              color: primaryColor,
              borderRadius: BorderRadius.circular(10),
            ),
            const SizedBox(height: 28),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text(
                question['question'],
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF111C33),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Select your answer',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            ...List.generate(options.length, (index) {
              final isSelected =
                  selectedAnswers[currentQuestion] == index;

              return GestureDetector(
                onTap: () {
                  setState(() {
                    selectedAnswers[currentQuestion] = index;
                  });
                },
                child: Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? primaryColor.withAlpha(20)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isSelected
                          ? primaryColor
                          : const Color(0xFFE2E8F0),
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isSelected
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                        color: primaryColor,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          options[index],
                          style: const TextStyle(fontSize: 15),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
            const Spacer(),
            Row(
              children: [
                if (currentQuestion > 0)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        setState(() {
                          currentQuestion--;
                        });
                      },
                      child: const Text('Previous'),
                    ),
                  ),
                if (currentQuestion > 0)
                  const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: () {
                      if (currentQuestion < questions.length - 1) {
                        setState(() {
                          currentQuestion++;
                        });
                      } else {
                        submitQuiz();
                      }
                    },
                    child: Text(
                      currentQuestion == questions.length - 1
                          ? 'Submit Quiz'
                          : 'Next Question',
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class StudyProgressScreen extends StatefulWidget {
  const StudyProgressScreen({super.key});

  @override
  State<StudyProgressScreen> createState() =>
      _StudyProgressScreenState();
}

class _StudyProgressScreenState extends State<StudyProgressScreen> {
  static const Color navy = Color(0xFF0B1F44);
  static const Color primary = Color(0xFF1D4E9E);
  static const Color background = Color(0xFFF5F7FB);
  static const Color muted = Color(0xFF64748B);

  int totalNotes = 0;
  int quizAttempts = 0;
  int completedLessons = 0;
  double averageScore = 0;

  List<String> lessons = [];
  List<Map<String, dynamic>> quizResults = [];

  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadStudyProgress();
  }

  Future<void> loadStudyProgress() async {
    final prefs = await SharedPreferences.getInstance();

    // Load notes
    final notesData = prefs.getString('skillpilot_study_notes_v1');

    int notesCount = 0;

    if (notesData != null && notesData.isNotEmpty) {
      try {
        final decoded = jsonDecode(notesData);
        if (decoded is List) {
          notesCount = decoded.length;
        }
      } catch (_) {}
    }

    // Load quiz history
    final quizData =
        prefs.getStringList('skillpilot_quiz_history_v1') ?? [];

    List<Map<String, dynamic>> results = [];
    double totalPercentage = 0;

    for (final item in quizData) {
      try {
        final decoded = jsonDecode(item);

        if (decoded is Map) {
          final result = Map<String, dynamic>.from(decoded);
          results.add(result);

          final percentage = double.tryParse(
            result['percentage'].toString(),
          ) ??
              0;

          totalPercentage += percentage;
        }
      } catch (_) {}
    }

    // Load completed lessons
    final completed =
        prefs.getStringList('skillpilot_completed_lessons_v1') ?? [];

    if (!mounted) return;

    setState(() {
      totalNotes = notesCount;
      quizAttempts = results.length;
      completedLessons = completed.length;
      lessons = completed;
      quizResults = results.reversed.toList();

      averageScore = results.isEmpty
          ? 0
          : totalPercentage / results.length;

      isLoading = false;
    });
  }

  String formatDate(dynamic value) {
    if (value == null) return 'Date unavailable';

    final date = DateTime.tryParse(value.toString());

    if (date == null) return value.toString();

    return '${date.day}/${date.month}/${date.year}';
  }

  Widget sectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: primary, size: 25),
        const SizedBox(width: 10),
        Text(
          title,
          style: const TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.bold,
            color: navy,
          ),
        ),
      ],
    );
  }

  Widget statisticCard({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
    required Color lightColor,
  }) {
    return Container(
      height: 125,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: navy.withOpacity(0.045),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            height: 38,
            width: 38,
            decoration: BoxDecoration(
              color: lightColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          Text(
            value,
            maxLines: 1,
            style: const TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
              color: navy,
            ),
          ),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              height: 1.2,
              color: muted,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget progressCard() {
    final progress = averageScore / 100;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [navy, primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: primary.withOpacity(0.18),
            blurRadius: 15,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.track_changes_rounded,
                color: Colors.white,
                size: 30,
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Quiz Performance',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(
                '${averageScore.round()}%',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            quizAttempts == 0
                ? 'Complete a quiz to see your performance.'
                : 'Your average score across all quiz attempts.',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 17),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              minHeight: 9,
              backgroundColor: Colors.white24,
              valueColor: const AlwaysStoppedAnimation<Color>(
                Color(0xFFFFA66B),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget completedLessonsCard() {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          if (lessons.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 15),
              child: Text(
                'No completed lessons yet.',
                style: TextStyle(color: muted),
              ),
            )
          else
            ...lessons.map(
                  (lesson) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 9),
                child: Row(
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      color: Color(0xFF35A66A),
                      size: 25,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        lesson,
                        style: const TextStyle(
                          color: navy,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.arrow_forward_ios_rounded,
                      color: muted,
                      size: 14,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget recentQuizCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          if (quizResults.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 15),
              child: Text(
                'No quiz attempts yet. Start your first quiz!',
                style: TextStyle(color: muted),
              ),
            )
          else
            ...quizResults.take(5).toList().asMap().entries.map((entry) {
              final result = entry.value;

              final score = result['score'] ?? 0;
              final total = result['total'] ?? 0;

              final percentage = double.tryParse(
                result['percentage'].toString(),
              ) ??
                  0;

              final date = formatDate(result['date']);

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    Container(
                      height: 42,
                      width: 42,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF1E8),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: const Icon(
                        Icons.emoji_events_rounded,
                        color: Color(0xFFFF8A4C),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Quiz Attempt ${quizResults.length - entry.key}',
                            style: const TextStyle(
                              color: navy,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$score / $total correct  •  $date',
                            style: const TextStyle(
                              color: muted,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F7EE),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${percentage.round()}%',
                        style: const TextStyle(
                          color: Color(0xFF26965A),
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Study Progress',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 21,
          ),
        ),
      ),
      body: isLoading
          ? const Center(
        child: CircularProgressIndicator(color: primary),
      )
          : RefreshIndicator(
        color: primary,
        onRefresh: loadStudyProgress,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Learning Journey Banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [navy, primary],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(23),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.school_rounded,
                      color: Colors.white,
                      size: 35,
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Your Learning Journey',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Track your study activities and progress.',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 26),

              // Overall Quiz Performance
              progressCard(),

              const SizedBox(height: 27),

              sectionTitle(
                'Your Statistics',
                Icons.bar_chart_rounded,
              ),

              const SizedBox(height: 15),

              // Statistics Grid
              GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 13,
                mainAxisSpacing: 13,
                childAspectRatio: 1.24,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  statisticCard(
                    icon: Icons.edit_note_rounded,
                    value: '$totalNotes',
                    label: 'Total Notes',
                    color: const Color(0xFF2196D2),
                    lightColor: const Color(0xFFE5F3FC),
                  ),
                  statisticCard(
                    icon: Icons.quiz_rounded,
                    value: '$quizAttempts',
                    label: 'Quizzes Attempted',
                    color: const Color(0xFFFF7043),
                    lightColor: const Color(0xFFFFEEE8),
                  ),
                  statisticCard(
                    icon: Icons.trending_up_rounded,
                    value: '${averageScore.round()}%',
                    label: 'Average Score',
                    color: const Color(0xFF35A66A),
                    lightColor: const Color(0xFFE8F7EE),
                  ),
                  statisticCard(
                    icon: Icons.menu_book_rounded,
                    value: '$completedLessons',
                    label: 'Completed Lessons',
                    color: const Color(0xFF8755C7),
                    lightColor: const Color(0xFFF1EAFE),
                  ),
                ],
              ),

              const SizedBox(height: 28),

              sectionTitle(
                'Completed Lessons',
                Icons.menu_book_rounded,
              ),

              const SizedBox(height: 14),

              completedLessonsCard(),

              const SizedBox(height: 28),

              sectionTitle(
                'Recent Quiz Results',
                Icons.emoji_events_rounded,
              ),

              const SizedBox(height: 14),

              recentQuizCard(),

              const SizedBox(height: 25),

              const Center(
                child: Text(
                  'Keep Learning. Keep Improving!',
                  style: TextStyle(
                    color: primary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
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
