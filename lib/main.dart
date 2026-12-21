import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'firebase_options.dart';
import 'package:camera/camera.dart';
import 'my_recordings_screen.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'ai_camera_practice_screen.dart';
import 'ai_chatbot_screen.dart';
import 'app_theme.dart';
import 'app_stats.dart';
import 'ai_quiz_screen.dart';
import 'edit_profile_screen.dart';
import 'skill_hub.dart';
import 'skill_screens.dart';
import 'art_screens.dart';
import 'academic_summarizer_v5_screen.dart';
import 'dart:typed_data';
import 'live_training_screen.dart';
import 'training_history_screen.dart';
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await FirebaseAppCheck.instance.activate(
    providerAndroid: const AndroidDebugProvider(),
  );

  await GoogleSignIn.instance.initialize();
  await loadSavedTheme();

  runApp(const SkillPilotApp());
}



// --------------------------------------------------
// THEME COLORS (change colors here)
// --------------------------------------------------

class AppColors {
  static const Color primary = kTeal;
  static const Color dark = kDeep;
  static const Color accent = Color(0xFF2F6FEB);
  static Color get bg => cBg;
  static Color get text => cText;
  static Color get muted => cMuted;
  static Color get soft => cSoft;
  static Color get border => cBorder;
}

// --------------------------------------------------
// CATEGORIES
// --------------------------------------------------

class SkillCategory {
  final String name;
  final IconData icon;
  final Color color;

  const SkillCategory({
    required this.name,
    required this.icon,
    required this.color,
  });
}

const List<SkillCategory> skillCategories = [
  SkillCategory(
    name: 'Cooking',
    icon: Icons.restaurant_outlined,
    color: Color(0xFF2F6FEB),
  ),
  SkillCategory(
    name: 'Gardening',
    icon: Icons.eco_outlined,
    color: Color(0xFF0EA5E9),
  ),
  SkillCategory(
    name: 'Art & Craft',
    icon: Icons.palette_outlined,
    color: Color(0xFF6366F1),
  ),
  SkillCategory(
    name: 'Laboratory',
    icon: Icons.science_outlined,
    color: Color(0xFF0891B2),
  ),
  SkillCategory(
    name: 'Study & Academics',
    icon: Icons.menu_book_outlined,
    color: Color(0xFF3B82F6),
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

class SkillPilotApp extends StatefulWidget {
  const SkillPilotApp({super.key});

  @override
  State<SkillPilotApp> createState() => _SkillPilotAppState();
}

class _SkillPilotAppState extends State<SkillPilotApp> {
  @override
  void initState() {
    super.initState();
    themeNotifier.addListener(onThemeChanged);
  }

  @override
  void dispose() {
    themeNotifier.removeListener(onThemeChanged);
    super.dispose();
  }

  // Colours are read at build time, so every screen is rebuilt once.
  void onThemeChanged() {
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      void rebuild(Element element) {
        element.markNeedsBuild();
        element.visitChildren(rebuild);
      }

      (context as Element).visitChildren(rebuild);
    });
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'SkillPilot AI',
    theme: skillPilotTheme(dark: isDarkMode),
    home: const SplashScreen(),
  );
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

    Future.delayed(const Duration(milliseconds: 2400), () {
      if (mounted) _getStarted();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _getStarted() {
    final user = FirebaseAuth.instance.currentUser;
    final signedIn = user != null && user.emailVerified;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => signedIn ? const HomeScreen() : const LoginScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(gradient: kGradient),
        child: SafeArea(
          child: FadeTransition(
            opacity: _fade,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                children: [
                  const Spacer(flex: 2),
                  ScaleTransition(
                    scale: _scale,
                    child: Container(
                      height: 130,
                      width: 130,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(40),
                        boxShadow: const [
                          BoxShadow(
                              color: Color(0x55000000),
                              blurRadius: 30,
                              offset: Offset(0, 14)),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(40),
                        child: Image.asset(
                          'assets/images/skillpilot_logo.png',
                          width: 130,
                          height: 130,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  const Text('SkillPilot AI',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 36,
                          fontWeight: FontWeight.w900)),
                  const SizedBox(height: 8),
                  const Text('STUDY BY CORTEX',
                      style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          letterSpacing: 4,
                          fontWeight: FontWeight.w700)),
                  const Spacer(flex: 2),
                  const SizedBox(
                    height: 26,
                    width: 26,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 56),
                ],
              ),
            ),
          ),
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
  final List<Widget> children;

  const AuthLayout({
    super.key,
    required this.title,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: kGradient),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              if (Navigator.canPop(context))
                const Align(
                  alignment: Alignment.centerLeft,
                  child: BackButton(color: Colors.white),
                ),
              const SizedBox(height: 14),
              const CircleAvatar(
                radius: 34,
                backgroundColor: Colors.white,
                child: Icon(Icons.psychology_alt_rounded,
                    size: 42, color: kTeal),
              ),
              const SizedBox(height: 12),
              Text(title,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w900)),
              const SizedBox(height: 22),
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: cBg,
                    borderRadius:
                    BorderRadius.vertical(top: Radius.circular(34)),
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 28, 24, 30),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: children,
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
    fillColor: cCard,
    border: border(AppColors.border),
    enabledBorder: border(AppColors.border),
    focusedBorder: border(AppColors.primary, 1.6),
  );
}

Widget orDivider() {
  return Padding(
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
      title: 'Welcome Back',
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
        GradientButton(
          label: 'Login',
          icon: Icons.login_rounded,
          loading: isLoading,
          onPressed: login,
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
          child: const Text('Create an Account'),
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
        GradientButton(
          label: 'Create Account',
          icon: Icons.person_add_alt_1_rounded,
          loading: isLoading,
          onPressed: createAccount,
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
  String searchQuery = '';
  String? photoPath;
  String savedName = '';

  @override
  void initState() {
    super.initState();
    loadProfile();
    profileTick.addListener(loadProfile);
  }

  @override
  void dispose() {
    profileTick.removeListener(loadProfile);
    super.dispose();
  }

  Future<void> loadProfile() async {
    final info = await loadProfileInfo();
    if (!mounted) return;
    setState(() {
      photoPath = info.photo;
      savedName = info.fullName;
    });
  }

  Widget avatar(double radius) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.soft,
      backgroundImage: photoPath != null ? FileImage(File(photoPath!)) : null,
      child: photoPath == null
          ? Icon(Icons.person_rounded,
          size: radius * 1.05, color: AppColors.primary)
          : null,
    );
  }

  void openScreen(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen))
        .then((_) {
      if (mounted) setState(() {});
    });
  }

  bool get isGuest => FirebaseAuth.instance.currentUser == null;

  String get userName {
    if (isGuest) return 'Guest';
    if (savedName.trim().isNotEmpty) return savedName.trim();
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
      buildPracticePage(),
      buildProgressPage(),
      buildProfilePage(),
    ];

    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: selectedIndex,
          children: pages,
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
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
      ),      bottomNavigationBar: Container(
      decoration: BoxDecoration(
        color: cCard,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        boxShadow: [
          BoxShadow(
            color: isDarkMode
                ? const Color(0x66000000)
                : const Color(0x337A92BC),
            blurRadius: 18,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        child: NavigationBar(
          height: 68,
          selectedIndex: selectedIndex,
          backgroundColor: cCard,
          surfaceTintColor: Colors.transparent,
          indicatorColor: AppColors.primary,
          onDestinationSelected: (index) {
            setState(() => selectedIndex = index);
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded, color: Colors.white),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.explore_outlined),
              selectedIcon: Icon(Icons.explore_rounded, color: Colors.white),
              label: 'Explore',
            ),
            NavigationDestination(
              icon: Icon(Icons.center_focus_weak_rounded),
              selectedIcon: Icon(Icons.center_focus_strong_rounded, color: Colors.white),
              label: 'Practice',
            ),
            NavigationDestination(
              icon: Icon(Icons.analytics_outlined),
              selectedIcon: Icon(Icons.analytics_rounded, color: Colors.white),
              label: 'Progress',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded, color: Colors.white),
              label: 'Profile',
            ),
          ],
        ),
      ),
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
            style: TextStyle(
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
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 90),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Hello, $firstName',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 25,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            IconButton.filledTonal(
              tooltip: 'Notifications',
              onPressed: () => openScreen(const NotificationsScreen()),
              icon: const Icon(Icons.notifications_none_rounded),
            ),
            const SizedBox(width: 6),
            const SizedBox(width: 2),
            GestureDetector(
              onTap: () => setState(() => selectedIndex = 4),
              child: avatar(20),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: kGradient,
            borderRadius: BorderRadius.circular(26),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Expanded(
                    child: Text(
                      'Learn. Practice.\nGrow with AI.',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        height: 1.25,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  Icon(Icons.psychology_alt_rounded,
                      size: 70, color: Colors.white24),
                ],
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => setState(() => selectedIndex = 2),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: kTeal,
                  minimumSize: const Size(64, 44),
                ),
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Start Practice'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const StreakCard(),
        const SizedBox(height: 22),
        sectionHeading('Quick Actions', ''),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: .92,
          children: [
            GridAction(
              icon: Icons.camera_alt_rounded,
              label: 'AI Camera',
              color: AppColors.primary,
              onTap: () => openScreen(const AICameraPracticeScreen()),
            ),
            GridAction(
              icon: Icons.auto_awesome_rounded,
              label: 'Ask Cortex',
              color: kGold,
              onTap: () => openScreen(AIChatbotScreen(onLogout: logout)),
            ),
            GridAction(
              icon: Icons.bolt_rounded,
              label: 'AI Quiz',
              color: kGoldDark,
              onTap: () => openScreen(const AiQuizScreen()),
            ),
            GridAction(
              icon: Icons.quiz_rounded,
              label: 'Quiz',
              color: kMint,
              onTap: () => openScreen(const StudyQuizScreen()),
            ),
            GridAction(
              icon: Icons.note_alt_rounded,
              label: 'Notes',
              color: const Color(0xFF2F9E6E),
              onTap: () => openScreen(const StudyNotesScreen()),
            ),
            GridAction(
              icon: Icons.video_library_rounded,
              label: 'Recordings',
              color: const Color(0xFF0891B2),
              onTap: () => openScreen(const MyRecordingsScreen()),
            ),
            GridAction(
              icon: Icons.menu_book_rounded,
              label: 'Resources',
              color: const Color(0xFF6366F1),
              onTap: () => openScreen(const LearningResourcesScreen()),
            ),
            GridAction(
              icon: Icons.star_rounded,
              label: 'Saved',
              color: kGold,
              onTap: () => openScreen(const SavedSkillsScreen()),
            ),
            GridAction(
              icon: Icons.insights_rounded,
              label: 'History',
              color: AppColors.primary,
              onTap: () => openScreen(const QuizHistoryScreen()),
            ),
            GridAction(
              icon: Icons.timer_rounded,
              label: 'Timer',
              color: AppColors.primary,
              onTap: () => openScreen(const TimerScreen()),
            ),
            GridAction(
              icon: Icons.military_tech_rounded,
              label: 'Badges',
              color: AppColors.primary,
              onTap: () => openScreen(const BadgesScreen()),
            ),
            GridAction(
              icon: Icons.flag_rounded,
              label: 'Challenge',
              color: AppColors.primary,
              onTap: () => openScreen(const DailyChallengeScreen()),
            ),
          ],
        ),
        const SizedBox(height: 22),
        sectionHeading(
          'Explore Skills',
          'View all',
          onAction: () => setState(() => selectedIndex = 1),
        ),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: skillCategories.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 13,
            mainAxisSpacing: 13,
            mainAxisExtent: 120,
          ),
          itemBuilder: (context, index) =>
              categoryCard(skillCategories[index]),
        ),
      ],
    );
  }


  // CATEGORY GRID CARD

  Widget categoryCard(SkillCategory category) {
    return Material(
      color: cCard,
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
                style: TextStyle(
                  color: AppColors.text,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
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
    final matches = skillCategories
        .where((c) =>
        c.name.toLowerCase().contains(searchQuery.toLowerCase()))
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 90),
      children: [
        Text(
          'Explore',
          style: TextStyle(
            color: AppColors.text,
            fontSize: 26,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          onChanged: (value) => setState(() => searchQuery = value.trim()),
          decoration: inputDecoration('Search skills', Icons.search_rounded),
        ),
        const SizedBox(height: 18),
        if (matches.isEmpty)
          const Center(child: Text('No skill found'))
        else
          for (final category in matches) categoryListItem(category),
      ],
    );
  }

  // AI PRACTICE PAGE

  Widget buildPracticePage() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 90),
      children: [
        Text(
          'AI Practice',
          style: TextStyle(
            color: AppColors.text,
            fontSize: 26,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 18),
        for (final category in skillCategories.take(4)) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(14),
            decoration: softCard(),
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(category.icon, color: category.color),
                    const SizedBox(width: 10),
                    Text(
                      category.name,
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => openScreen(AICameraPracticeScreen(
                            categoryName: category.name)),
                        icon: const Icon(Icons.camera_alt_rounded, size: 19),
                        label: const Text('AI Camera'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => openScreen(
                            LivePracticeCamera(categoryName: category.name)),
                        icon: const Icon(Icons.videocam_rounded, size: 19),
                        label: const Text('Record'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }


  Widget categoryListItem(SkillCategory category) {
    return Container(
      margin: const EdgeInsets.only(bottom: 11),
      decoration: BoxDecoration(
        color: cCard,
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
          style: TextStyle(
            color: AppColors.text,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
        trailing: Icon(
          Icons.arrow_forward_ios_rounded,
          color: AppColors.muted,
          size: 15,
        ),
      ),
    );
  }


  // PROGRESS PAGE

  Future<List<dynamic>> loadProgressBundle() async {
    final files = await loadPracticeSessions();
    final history = await loadQuizHistory();
    final stats = await loadStats();
    return [files, history, stats];
  }

  Widget miniStat(IconData icon, String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: softCard(16),
        child: Column(
          children: [
            Icon(icon, color: AppColors.primary, size: 20),
            const SizedBox(height: 5),
            Text(
              value,
              style: TextStyle(
                color: AppColors.text,
                fontSize: 17,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              label,
              style: TextStyle(color: AppColors.muted, fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildProgressPage() {
    return FutureBuilder<List<dynamic>>(
      future: loadProgressBundle(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final videos = snapshot.data![0] as List<File>;
        final history = snapshot.data![1] as List<Map<String, dynamic>>;
        final stats = snapshot.data![2] as StatsData;

        final categories = videos
            .map((file) => file.parent.path.split(Platform.pathSeparator).last)
            .toSet();

        int avg = 0;
        if (history.isNotEmpty) {
          int sum = 0;
          for (final h in history) {
            sum += (h['percentage'] as num?)?.toInt() ?? 0;
          }
          avg = (sum / history.length).round();
        }

        final recent = videos.take(4).toList();

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 90),
          children: [
            Text(
              'My Progress',
              style: TextStyle(
                color: AppColors.text,
                fontSize: 24,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                miniStat(Icons.play_circle_outline_rounded,
                    '${videos.length}', 'Sessions'),
                const SizedBox(width: 10),
                miniStat(Icons.category_outlined, '${categories.length}',
                    'Skills'),
                const SizedBox(width: 10),
                miniStat(Icons.quiz_outlined, '$avg%', 'Quiz avg'),
                const SizedBox(width: 10),
                miniStat(Icons.local_fire_department_outlined,
                    '${stats.streak}', 'Streak'),
              ],
            ),
            const SizedBox(height: 16),
            ActionTile(
              icon: Icons.insights_rounded,
              title: 'Study Progress',
              onTap: () => openScreen(const StudyProgressScreen()),
            ),
            ActionTile(
              icon: Icons.history_rounded,
              title: 'Quiz History',
              onTap: () => openScreen(const QuizHistoryScreen()),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Recent Practice',
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (videos.isNotEmpty)
                  TextButton(
                    onPressed: () => openScreen(const MyRecordingsScreen()),
                    child: const Text('View all',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            if (recent.isEmpty)
              Text(
                'No practice sessions yet',
                style: TextStyle(color: AppColors.muted),
              )
            else
              for (final file in recent)
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: softCard(16),
                  child: ListTile(
                    dense: true,
                    leading: const Icon(
                      Icons.video_library_outlined,
                      color: AppColors.primary,
                    ),
                    title: Text(
                      file.parent.path.split(Platform.pathSeparator).last,
                      style: TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                    subtitle: Text(
                      file.lastModifiedSync().toString().substring(0, 16),
                      style: TextStyle(color: AppColors.muted, fontSize: 11),
                    ),
                    trailing: const Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ),
                ),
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
        color: cCard,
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
            style: TextStyle(
              color: AppColors.text,
              fontSize: 25,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            title,
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  // PROFILE PAGE

  Widget profileRow(IconData icon, String title, VoidCallback onTap,
      {bool danger = false, bool arrow = true}) {
    final tint = danger ? const Color(0xFFE5484D) : AppColors.text;
    return ListTile(
      onTap: onTap,
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 2),
      leading: Icon(icon,
          color: danger ? const Color(0xFFE5484D) : AppColors.muted, size: 22),
      title: Text(
        title,
        style: TextStyle(
          color: tint,
          fontWeight: FontWeight.w600,
          fontSize: 14.5,
        ),
      ),
      trailing: arrow
          ? Icon(Icons.chevron_right_rounded, color: AppColors.muted)
          : null,
    );
  }

  Widget profileDivider() => Divider(
    height: 1,
    indent: 18,
    endIndent: 18,
    color: AppColors.border,
  );

  Widget buildProfilePage() {
    final user = FirebaseAuth.instance.currentUser;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 90),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'My Profile',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: AppColors.text,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Settings',
              onPressed: () => openScreen(const SettingsScreen()),
              icon: Icon(Icons.settings_outlined, color: AppColors.text),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: softCard(24),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => openScreen(const EditProfileScreen()),
                child: Stack(
                  children: [
                    avatar(40),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          gradient: kGradient,
                          shape: BoxShape.circle,
                          border: Border.all(color: cCard, width: 2),
                        ),
                        child: const Icon(Icons.camera_alt_rounded,
                            size: 12, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isGuest ? 'Guest' : userName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      user?.email ?? 'Guest Account',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: AppColors.muted),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => openScreen(const EditProfileScreen()),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(110, 36),
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                      ),
                      child: const Text('Edit Profile'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ProfileStatsRow(
          onNotes: () => openScreen(const StudyNotesScreen()),
        ),
        const SizedBox(height: 18),
        Container(
          decoration: softCard(22),
          child: Column(
            children: [
              profileRow(Icons.star_outline_rounded, 'Saved Skills',
                      () => openScreen(const SavedSkillsScreen())),
              profileDivider(),
              profileRow(Icons.insights_rounded, 'Quiz History',
                      () => openScreen(const QuizHistoryScreen())),
              profileDivider(),
              profileRow(Icons.note_alt_outlined, 'My Notes',
                      () => openScreen(const StudyNotesScreen())),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          decoration: softCard(22),
          child: Column(
            children: [
              profileRow(Icons.video_library_outlined, 'My Recordings',
                      () => openScreen(const MyRecordingsScreen())),
              profileDivider(),
              profileRow(Icons.notifications_none_rounded, 'Notifications',
                      () => openScreen(const NotificationsScreen())),
              profileDivider(),
              profileRow(Icons.settings_outlined, 'Settings',
                      () => openScreen(const SettingsScreen())),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          decoration: softCard(22),
          child: profileRow(Icons.logout_rounded, 'Log Out', logout,
              danger: true, arrow: false),
        ),
        const SizedBox(height: 20),
        Center(
          child: Text(
            'App version 1.0.0',
            style: TextStyle(color: AppColors.muted, fontSize: 11),
          ),
        ),
      ],
    );
  }

  Widget profileSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        title,
        style: TextStyle(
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
        color: cCard,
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
            ? Icon(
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
      appBar: AppBar(
        title: const Text('Account Information'),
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

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> changePassword(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final email = FirebaseAuth.instance.currentUser?.email;
    if (email == null) {
      messenger.showSnackBar(
          const SnackBar(content: Text('Please login first.')));
      return;
    }
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      messenger.showSnackBar(
          SnackBar(content: Text('Reset link sent to $email')));
    } catch (_) {
      messenger.showSnackBar(
          const SnackBar(content: Text('Could not send reset email.')));
    }
  }

  Future<void> confirmAndRun(BuildContext context, String title,
      String message, Future<void> Function() action, String done) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Confirm')),
        ],
      ),
    );
    if (ok == true) {
      await action();
      messenger.showSnackBar(SnackBar(content: Text(done)));
    }
  }

  Future<void> chooseGoal(BuildContext context) async {
    final stats = await loadStats();
    if (!context.mounted) return;
    final chosen = await showDialog<int>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('Daily goal'),
        children: [
          for (final g in [1, 2, 3, 5, 7, 10])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, g),
              child: Row(
                children: [
                  Icon(
                    stats.goal == g
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 12),
                  Text('$g activities per day'),
                ],
              ),
            ),
        ],
      ),
    );
    if (chosen != null) await setDailyGoal(chosen);
  }

  Widget heading(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 12),
      child: Text(
        title,
        style: TextStyle(
          color: cMuted,
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          heading('APPEARANCE'),
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(16),
            decoration: softCard(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.palette_outlined,
                        color: AppColors.primary),
                    const SizedBox(width: 12),
                    Text('Theme',
                        style: TextStyle(
                            color: cText,
                            fontWeight: FontWeight.w800,
                            fontSize: 15)),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<bool>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(
                        value: false,
                        icon: Icon(Icons.light_mode_rounded),
                        label: Text('Light'),
                      ),
                      ButtonSegment(
                        value: true,
                        icon: Icon(Icons.dark_mode_rounded),
                        label: Text('Dark'),
                      ),
                    ],
                    selected: {isDarkMode},
                    onSelectionChanged: (value) => setDarkMode(value.first),
                  ),
                ),
              ],
            ),
          ),
          heading('STUDY'),
          ActionTile(
            icon: Icons.flag_rounded,
            title: 'Daily Goal',
            color: kGoldDark,
            onTap: () => chooseGoal(context),
          ),
          ActionTile(
            icon: Icons.history_rounded,
            title: 'Clear Quiz History',
            onTap: () => confirmAndRun(
              context,
              'Clear quiz history?',
              'All saved quiz results will be deleted.',
              clearQuizHistory,
              'Quiz history cleared',
            ),
          ),
          ActionTile(
            icon: Icons.local_fire_department_rounded,
            title: 'Reset Streak',
            color: kGoldDark,
            onTap: () => confirmAndRun(
              context,
              'Reset streak?',
              'Your streak and daily progress will start again from zero.',
              resetStreak,
              'Streak reset',
            ),
          ),
          heading('ACCOUNT'),
          ActionTile(
            icon: Icons.lock_reset_rounded,
            title: 'Change Password',
            onTap: () => changePassword(context),
          ),
          heading('ABOUT'),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: softCard(18),
            child: Row(
              children: [
                const Icon(Icons.psychology_alt_rounded,
                    color: AppColors.primary, size: 34),
                const SizedBox(width: 14),
                Expanded(
                  child: Text('SkillPilot AI',
                      style: TextStyle(
                          color: cText,
                          fontWeight: FontWeight.w800,
                          fontSize: 16)),
                ),
                Text('v1.0.0', style: TextStyle(color: cMuted)),
              ],
            ),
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
      return const Color(0xFF2F6FEB);
    } else if (name.contains('gardening')) {
      return const Color(0xFF0EA5E9);
    } else if (name.contains('art')) {
      return const Color(0xFF6366F1);
    } else if (name.contains('laboratory')) {
      return const Color(0xFF0891B2);
    } else {
      return const Color(0xFF3B82F6);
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

    final bool isStudy =
    category.name.toLowerCase().contains('study');

    return Scaffold(
      appBar: AppBar(
        title: Text(category.name),
        elevation: 0,
        actions: [FavoriteButton(name: category.name)],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // CATEGORY HEADER
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [kDeep, accent],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(26),
              ),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 36,
                    backgroundColor: Colors.white,
                    child: Icon(categoryIcon, size: 38, color: accent),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    category.name,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            ...buildSkillTools(context, category.name),
            ActionTile(
              icon: Icons.quiz_rounded,
              title: 'Take Quiz',
              color: const Color(0xFF2F6FEB),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => StudyQuizScreen(category: category.name),
                ),
              ),
            ),
            ActionTile(
              icon: Icons.auto_awesome_rounded,
              title: 'Ask Cortex',
              color: const Color(0xFF3B82F6),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const AIChatbotScreen(),
                ),
              ),
            ),
            if (!isStudy)
              ActionTile(
                icon: Icons.videocam_rounded,
                title: 'Record Practice',
                color: accent,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        LivePracticeCamera(categoryName: category.name),
                  ),
                ),
              ),
            if (!isStudy) ...[
              _activityCard(
                icon: Icons.smart_toy_rounded,
                title: 'AI Camera',
                accent: const Color(0xFF2F6FEB),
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

            if (!isStudy)
              _activityCard(
                icon: Icons.play_circle_fill_rounded,
                title: 'Live AI Training',
                accent: const Color(0xFF10B981),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => LiveTrainingScreen(
                        categoryName: category.name,
                      ),
                    ),
                  );
                },
              ),

            if (isStudy) ...[
              _activityCard(
                icon: Icons.auto_awesome_rounded,
                title: 'AI Academic Summarizer',
                accent: const Color(0xFF6366F1),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const AcademicSummarizerV5Screen(),
                    ),
                  );
                },
              ),
              _activityCard(
                icon: Icons.note_alt_rounded,
                title: 'Study Notes',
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
                icon: Icons.menu_book_rounded,
                title: 'Learning Resources',
                accent: const Color(0xFF0EA5E9),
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
                accent: const Color(0xFF2F6FEB),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const StudyProgressScreen(),
                    ),
                  );
                },

              ),

            ]

            else ...[
              _activityCard(
                icon: Icons.video_library_rounded,
                title: 'My Recordings',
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
                icon: Icons.history_rounded,
                title: 'Training History',
                accent: const Color(0xFF10B981),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => TrainingHistoryScreen(
                        categoryName: category.name,
                      ),
                    ),
                  );
                },
              ),
              _activityCard(
                icon: Icons.cloud_upload_rounded,
                title: 'Upload Practice Video',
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
    required Color accent,
    required VoidCallback onTap,
  }) {
    return ActionTile(icon: icon, title: title, color: accent, onTap: onTap);
  }
}



class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool practiceReminders = true;
  bool learningTips = true;
  bool progressUpdates = true;
  bool quizResults = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      practiceReminders = prefs.getBool('notify_practice') ?? true;
      learningTips = prefs.getBool('notify_tips') ?? true;
      progressUpdates = prefs.getBool('notify_progress') ?? true;
      quizResults = prefs.getBool('notify_quiz') ?? true;
    });
  }

  Future<void> store(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }

  Widget option(String title, IconData icon, bool value,
      ValueChanged<bool> onChanged) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: softCard(16),
      child: Material(
        type: MaterialType.transparency,
        child: SwitchListTile(
          secondary: Icon(icon, color: AppColors.primary),
          title: Text(title,
              style: TextStyle(
                  fontWeight: FontWeight.w700, color: cText)),
          value: value,
          onChanged: onChanged,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          option('Practice Reminders', Icons.alarm_rounded,
              practiceReminders, (value) {
                setState(() => practiceReminders = value);
                store('notify_practice', value);
              }),
          option('Learning Tips', Icons.lightbulb_outline_rounded,
              learningTips, (value) {
                setState(() => learningTips = value);
                store('notify_tips', value);
              }),
          option('Progress Updates', Icons.trending_up_rounded,
              progressUpdates, (value) {
                setState(() => progressUpdates = value);
                store('notify_progress', value);
              }),
          option('Quiz Results', Icons.emoji_events_outlined, quizResults,
                  (value) {
                setState(() => quizResults = value);
                store('notify_quiz', value);
              }),
        ],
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
  String noteQuery = '';

  List<int> get visibleNotes {
    final q = noteQuery.toLowerCase();
    final list = <int>[];
    for (int i = 0; i < notes.length; i++) {
      final n = notes[i];
      final hay =
      '${n['title']} ${n['subject']} ${n['content']}'.toLowerCase();
      if (q.isEmpty || hay.contains(q)) list.add(i);
    }
    list.sort((a, b) {
      final pa = notes[a]['pinned'] == true ? 0 : 1;
      final pb = notes[b]['pinned'] == true ? 0 : 1;
      return pa.compareTo(pb);
    });
    return list;
  }

  Future<void> togglePin(int index) async {
    setState(() => notes[index]['pinned'] = notes[index]['pinned'] != true);
    await saveNotes();
  }

  final Color studyColor = const Color(0xFF2F6FEB);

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

  Future<void> addNote({int? editIndex}) async {
    final existing = editIndex == null ? null : notes[editIndex];
    final subjectController =
    TextEditingController(text: existing?['subject'] ?? '');
    final titleController =
    TextEditingController(text: existing?['title'] ?? '');
    final contentController =
    TextEditingController(text: existing?['content'] ?? '');

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(editIndex == null ? 'Create Study Note' : 'Edit Study Note'),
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
      final Map<String, dynamic> data = {
        'subject': subjectController.text.trim(),
        'title': titleController.text.trim(),
        'content': contentController.text.trim(),
        'createdAt':
        existing?['createdAt'] ?? DateTime.now().toIso8601String(),
        'pinned': existing?['pinned'] ?? false,
      };
      if (editIndex == null) {
        notes.insert(0, data);
      } else {
        notes[editIndex] = data;
      }

      await saveNotes();
      recordActivity();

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
      appBar: AppBar(
        title: const Text(
          'Study Notes',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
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
              Text(
                'No Study Notes Yet',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: cText,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Tap Add Note',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF64748B)),
              ),
            ],
          ),
        ),
      )
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: visibleNotes.length + 1,
        itemBuilder: (context, position) {
          if (position == 0) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: TextField(
                onChanged: (v) => setState(() => noteQuery = v.trim()),
                decoration: InputDecoration(
                  hintText: 'Search notes',
                  prefixIcon: const Icon(Icons.search_rounded),
                  filled: true,
                  fillColor: cCard,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: cBorder),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: cBorder),
                  ),
                ),
              ),
            );
          }
          final index = visibleNotes[position - 1];
          final note = notes[index];

          return Card(
            color: cCard,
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
                  note['pinned'] == true
                      ? Icons.push_pin_rounded
                      : Icons.description_rounded,
                  color: studyColor,
                ),
              ),
              title: Text(
                note['title'] ?? '',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: cText,
                ),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(note['subject'] ?? ''),
              ),
              onTap: () => viewNote(note),
              trailing: PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert_rounded, color: kMuted),
                shape: menuShape(),
                onSelected: (value) async {
                  if (value == 'view') {
                    viewNote(note);
                  } else if (value == 'pin') {
                    togglePin(index);
                  } else if (value == 'edit') {
                    addNote(editIndex: index);
                  } else if (value == 'copy') {
                    await Clipboard.setData(ClipboardData(
                      text:
                      '${note['title']}\n${note['subject']}\n\n${note['content']}',
                    ));
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Note copied')),
                    );
                  } else if (value == 'delete') {
                    deleteNote(index);
                  }
                },
                itemBuilder: (context) => [
                  menuEntry('view', Icons.visibility_outlined, 'Open'),
                  menuEntry(
                      'pin',
                      note['pinned'] == true
                          ? Icons.push_pin_outlined
                          : Icons.push_pin_rounded,
                      note['pinned'] == true ? 'Unpin' : 'Pin to top'),
                  menuEntry('edit', Icons.edit_outlined, 'Edit'),
                  menuEntry('copy', Icons.copy_rounded, 'Copy'),
                  const PopupMenuDivider(),
                  menuEntry('delete', Icons.delete_outline, 'Delete',
                      danger: true),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class StudyQuizScreen extends StatefulWidget {
  final String category;

  const StudyQuizScreen({super.key, this.category = 'Study & Academics'});

  @override
  State<StudyQuizScreen> createState() =>
      _StudyQuizScreenState();
}

class LearningResourcesScreen extends StatelessWidget {
  const LearningResourcesScreen({super.key});

  static const Color primary = Color(0xFF2F6FEB);

  final List<Map<String, dynamic>> resources = const [
    {
      'category': 'Programming',
      'icon': Icons.code_rounded,
      'color': Color(0xFF2F6FEB),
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
      'color': Color(0xFF0EA5E9),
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
      'color': Color(0xFF6366F1),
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
      appBar: AppBar(
        title: const Text('Learning Resources'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF2F6FEB), Color(0xFF6366F1)],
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
              ],
            ),
          ),
          const SizedBox(height: 22),
          for (final resource in resources) ...[
            Text(
              resource['category'] as String,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: cText,
              ),
            ),
            const SizedBox(height: 10),
            for (final topic in resource['topics'] as List<String>)
              Card(
                color: cCard,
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


  static const Color primary = Color(0xFF2F6FEB);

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
      appBar: AppBar(
        title: const Text('Lesson Details'),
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
              color: cCard,
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: cSoft,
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
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: cText,
        ),
      ),
    );
  }

  Widget _contentCard(Widget child) {
    return Card(
      color: cCard,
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
  final Color primaryColor = const Color(0xFF2F6FEB);

  late final List<Map<String, dynamic>> questions =
      banks[widget.category] ?? studyQuestions;

  static const Map<String, List<Map<String, dynamic>>> banks = {
    'Cooking': [
      {'question': 'Which grip protects your fingers while cutting?', 'options': ['Flat fingers', 'Curled fingertips', 'Thumb forward'], 'answer': 1},
      {'question': 'Where should a pot handle point?', 'options': ['Outward', 'Inward', 'Over the flame'], 'answer': 1},
      {'question': 'First step before cooking?', 'options': ['Wash your hands', 'Add salt', 'Light all burners'], 'answer': 0},
      {'question': 'How do you put out a small oil fire?', 'options': ['Pour water', 'Cover with a lid', 'Fan it'], 'answer': 1},
      {'question': 'Raw meat should be kept:', 'options': ['Above salad', 'Below ready food', 'On the counter'], 'answer': 1},
    ],
    'Gardening': [
      {'question': 'Best place to water a plant:', 'options': ['Leaves', 'Base of the plant', 'Flowers'], 'answer': 1},
      {'question': 'Why does a pot need drainage holes?', 'options': ['To prevent root rot', 'For decoration', 'To lose soil'], 'answer': 0},
      {'question': 'Plants make food using:', 'options': ['Photosynthesis', 'Digestion', 'Freezing'], 'answer': 0},
      {'question': 'Hold a seedling by its:', 'options': ['Stem', 'Roots', 'Leaves and soil'], 'answer': 2},
      {'question': 'Best time to water in summer:', 'options': ['Noon', 'Early morning', 'Never'], 'answer': 1},
    ],
    'Art & Craft': [
      {'question': 'Red mixed with blue makes:', 'options': ['Green', 'Purple', 'Orange'], 'answer': 1},
      {'question': 'Which are primary colours in paint?', 'options': ['Red, yellow, blue', 'Green, orange, purple', 'Black, white, grey'], 'answer': 0},
      {'question': 'Shading is darkest:', 'options': ['Facing the light', 'Away from the light', 'On the highlight'], 'answer': 1},
      {'question': 'After painting, a brush should be:', 'options': ['Left in water', 'Washed and dried flat', 'Left to harden'], 'answer': 1},
      {'question': 'A sharpener is used for:', 'options': ['Pencils', 'Paintbrushes', 'Glue'], 'answer': 0},
    ],
    'Laboratory': [
      {'question': 'A meniscus is read:', 'options': ['From above', 'At eye level', 'From below'], 'answer': 1},
      {'question': 'Start a microscope on:', 'options': ['Lowest power', 'Highest power', 'Oil lens'], 'answer': 0},
      {'question': 'Which measures small volumes most precisely?', 'options': ['Beaker', 'Pipette', 'Flask'], 'answer': 1},
      {'question': 'Acid dilution rule:', 'options': ['Add water to acid', 'Add acid to water', 'Shake dry acid'], 'answer': 1},
      {'question': 'Eye protection is:', 'options': ['Optional', 'Worn during practicals', 'Only for teachers'], 'answer': 1},
    ],
  };

  static const List<Map<String, dynamic>> studyQuestions = [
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
      'category': widget.category,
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
    statsTick.value++;
    recordActivity();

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
      appBar: AppBar(
        title: Text('${widget.category} Quiz'),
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
                color: cCard,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text(
                question['question'],
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: cText,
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
                        : cCard,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isSelected
                          ? primaryColor
                          : cBorder,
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
  static const Color navy = Color(0xFF1E2A4A);
  static const Color primary = Color(0xFF2F6FEB);
  static Color get background => cBg;
  static Color get ink => cText;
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
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.bold,
            color: ink,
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
      height: 100,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cBorder),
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
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
              color: ink,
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
                Color(0xFFFBBF24),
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
        color: cCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cBorder),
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
                        style: TextStyle(
                          color: ink,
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
        color: cCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cBorder),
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
                        color: const Color(0xFFE3ECFA),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: const Icon(
                        Icons.emoji_events_rounded,
                        color: Color(0xFF2F6FEB),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Quiz Attempt ${quizResults.length - entry.key}',
                            style: TextStyle(
                              color: ink,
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
                    color: const Color(0xFF2F6FEB),
                    lightColor: const Color(0xFFE3ECFA),
                  ),
                  statisticCard(
                    icon: Icons.quiz_rounded,
                    value: '$quizAttempts',
                    label: 'Quizzes Attempted',
                    color: const Color(0xFF3B82F6),
                    lightColor: const Color(0xFFE3ECFA),
                  ),
                  statisticCard(
                    icon: Icons.trending_up_rounded,
                    value: '${averageScore.round()}%',
                    label: 'Average Score',
                    color: const Color(0xFF0EA5E9),
                    lightColor: const Color(0xFFDFF3FB),
                  ),
                  statisticCard(
                    icon: Icons.menu_book_rounded,
                    value: '$completedLessons',
                    label: 'Completed Lessons',
                    color: const Color(0xFF3B82F6),
                    lightColor: const Color(0xFFE3ECFA),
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


// --------------------------------------------------
// SAVED SKILLS
// --------------------------------------------------

class SavedSkillsScreen extends StatefulWidget {
  const SavedSkillsScreen({super.key});

  @override
  State<SavedSkillsScreen> createState() => _SavedSkillsScreenState();
}

class _SavedSkillsScreenState extends State<SavedSkillsScreen> {
  Set<String> favorites = {};
  bool loading = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final favs = await loadFavorites();
    if (!mounted) return;
    setState(() {
      favorites = favs;
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final saved =
    skillCategories.where((c) => favorites.contains(c.name)).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Saved Skills')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : saved.isEmpty
          ? Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.star_rounded, size: 70, color: kGold),
              const SizedBox(height: 14),
              Text('Nothing saved yet',
                  style: TextStyle(
                      color: cText,
                      fontSize: 20,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text('Tap the star inside any skill',
                  style: TextStyle(color: cMuted)),
            ],
          ),
        ),
      )
          : ListView(
        padding: const EdgeInsets.all(20),
        children: [
          for (final c in saved)
            ActionTile(
              icon: c.icon,
              title: c.name,
              color: c.color,
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CategoryDetailScreen(category: c),
                  ),
                );
                load();
              },
            ),
        ],
      ),
    );
  }
}


// --------------------------------------------------
// LIVE CAMERA (practice recording)
// --------------------------------------------------

class LivePracticeCamera extends StatefulWidget {
  final String categoryName;

  const LivePracticeCamera({
    super.key,
    required this.categoryName,
  });

  @override
  State<LivePracticeCamera> createState() => _LivePracticeCameraState();
}

class _LivePracticeCameraState extends State<LivePracticeCamera> {
  CameraController? _controller;

  bool _isLoading = true;
  bool _isRecording = false;

  String? _errorMessage;
  String? _recordedVideoPath;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    try {
      final cameras = await availableCameras();

      if (cameras.isEmpty) {
        throw Exception('No camera found on this device.');
      }

      final camera = cameras.firstWhere(
            (camera) =>
        camera.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        camera,
        ResolutionPreset.high,
        enableAudio: true,
      );

      await controller.initialize();

      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _controller = controller;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _startRecording() async {
    if (_controller == null ||
        !_controller!.value.isInitialized ||
        _isRecording) {
      return;
    }

    try {
      await _controller!.startVideoRecording();

      if (!mounted) return;

      setState(() {
        _isRecording = true;
        _recordedVideoPath = null;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Recording error: $e'),
        ),
      );
    }
  }

  Future<void> _stopRecording() async {
    if (_controller == null || !_isRecording) return;

    try {
      final video = await _controller!.stopVideoRecording();

      // Get permanent app storage directory.
      final appDirectory =
      await getApplicationDocumentsDirectory();

      // Create category-wise folders.
      final categoryFolderName = widget.categoryName
          .replaceAll(RegExp(r'[^\w\s-]'), '')
          .trim()
          .replaceAll(RegExp(r'\s+'), '_');

      final recordingsDirectory = Directory(
        '${appDirectory.path}/SkillPilotAI/recordings/$categoryFolderName',
      );

      if (!await recordingsDirectory.exists()) {
        await recordingsDirectory.create(
          recursive: true,
        );
      }

      // Generate unique video filename.
      final timestamp =
          DateTime.now().millisecondsSinceEpoch;

      final savedFile = File(
        '${recordingsDirectory.path}/practice_$timestamp.mp4',
      );

      // Copy recorded video into permanent app storage.
      await File(video.path).copy(savedFile.path);

      if (!mounted) return;

      setState(() {
        _isRecording = false;
        _recordedVideoPath = savedFile.path;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${widget.categoryName} video saved successfully!',
          ),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 4),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isRecording = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not save video: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF070D1A),
      appBar: AppBar(
        title: Text(
          '${widget.categoryName} Practice',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: const Color(0xFF1E2A4A),
        foregroundColor: Colors.white,
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: Colors.white,
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Camera Error:\n$_errorMessage',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    if (_controller == null ||
        !_controller!.value.isInitialized) {
      return const Center(
        child: Text(
          'Camera is not available.',
          style: TextStyle(color: Colors.white),
        ),
      );
    }

    return Column(
      children: [
        const SizedBox(height: 16),

        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _isRecording
                  ? Icons.fiber_manual_record
                  : Icons.camera_alt,
              color: _isRecording
                  ? Colors.red
                  : Colors.greenAccent,
              size: 16,
            ),
            const SizedBox(width: 8),
            Text(
              _isRecording
                  ? 'RECORDING IN PROGRESS'
                  : 'CAMERA READY',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
          ],
        ),

        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: CameraPreview(_controller!),
            ),
          ),
        ),

        ElevatedButton.icon(
          onPressed: _isRecording
              ? _stopRecording
              : _startRecording,
          icon: Icon(
            _isRecording
                ? Icons.stop_circle
                : Icons.fiber_manual_record,
          ),
          label: Text(
            _isRecording
                ? 'Stop Recording'
                : 'Start Recording',
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: _isRecording
                ? Colors.red
                : const Color(0xFF2F6FEB),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(
              horizontal: 30,
              vertical: 16,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),

        const SizedBox(height: 16),

        Text(
          'Practice category: ${widget.categoryName}',
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 14,
          ),
        ),

        if (_recordedVideoPath != null)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                const Icon(
                  Icons.check_circle,
                  color: Colors.greenAccent,
                  size: 25,
                ),
                const SizedBox(height: 6),
                const Text(
                  'Video saved successfully!',
                  style: TextStyle(
                    color: Colors.greenAccent,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

        const SizedBox(height: 20),
      ],
    );
  }
}
