import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'firebase_options.dart';
import 'live_camera_screen.dart';
import 'my_recordings_screen.dart';

Future<void> main() async {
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

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.psychology_alt_rounded,
                            color: AppColors.primary, size: 30),
                        SizedBox(width: 8),
                        Text(
                          'SkillPilot AI',
                          style: TextStyle(
                            color: AppColors.text,
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 30),
                      child: SizedBox(
                        width: 180,
                        child: Wrap(
                          spacing: 14,
                          runSpacing: 14,
                          alignment: WrapAlignment.center,
                          children: [
                            for (final category in skillCategories)
                              Container(
                                height: 82,
                                width: 82,
                                decoration: BoxDecoration(
                                  color: category.color.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(32),
                                ),
                                child: Icon(category.icon,
                                    color: category.color, size: 40),
                              ),
                          ],
                        ),
                      ),
                    ),
                    Column(
                      children: [
                        const Text(
                          'Learn Skills.\nPractice. Improve.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.text,
                            fontSize: 32,
                            height: 1.2,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Your AI-powered practical learning partner.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.muted),
                        ),
                        const SizedBox(height: 28),
                        FilledButton(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const LoginScreen(),
                            ),
                          ),
                          child: const Text('Get Started'),
                        ),
                      ],
                    ),
                  ],
                ),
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
    return name?.trim().isNotEmpty == true ? name!.trim() : 'Learner';
  }

  String get firstName => userName.split(' ').first;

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
      bottomNavigationBar: NavigationBar(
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
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'SKILLPILOT AI',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 11,
                      letterSpacing: 2,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    'Hello, $firstName',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.text,
                      fontSize: 25,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'What skill will you develop today?',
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
              borderRadius: BorderRadius.circular(16),
              child: Container(
                height: 48,
                width: 48,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Icon(
                  Icons.person_outline_rounded,
                  color: AppColors.primary,
                  size: 26,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 26),

        // AI PRACTICE FEATURE

        Container(
          padding: const EdgeInsets.all(21),
          decoration: BoxDecoration(
            color: AppColors.dark,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    height: 35,
                    width: 35,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.auto_awesome_rounded,
                      color: Color(0xFF9EC5FF),
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'AI LEARNING STUDIO',
                    style: TextStyle(
                      color: Color(0xFFB9D2F8),
                      fontSize: 10,
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const Text(
                'Learn by doing.',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 25,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 7),
              const Text(
                'Choose a practical skill and explore its guided learning activities.',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 19),
              SizedBox(
                height: 43,
                child: FilledButton(
                  onPressed: () => setState(() => selectedIndex = 1),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.dark,
                    minimumSize: const Size(0, 43),
                    padding: const EdgeInsets.symmetric(horizontal: 17),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Explore learning',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                      SizedBox(width: 8),
                      Icon(Icons.arrow_forward_rounded, size: 16),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 27),

        sectionHeading(
          'Learning areas',
          'View all',
          onAction: () => setState(() => selectedIndex = 1),
        ),

        const SizedBox(height: 10),

        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 4,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            mainAxisExtent: 137,
          ),
          itemBuilder: (context, index) {
            return categoryCard(skillCategories[index]);
          },
        ),

        const SizedBox(height: 13),

        categoryListItem(skillCategories[4]),

        const SizedBox(height: 24),

        // LEARNING APPROACH

        Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: const Row(
            children: [
              Icon(
                Icons.lightbulb_outline_rounded,
                color: AppColors.primary,
                size: 27,
              ),
              SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Practice makes progress',
                      style: TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Build real-world skills one step at a time.',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 11,
                      ),
                    ),
                  ],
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
        contentPadding:
        const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
        leading: Container(
          height: 43,
          width: 43,
          decoration: BoxDecoration(
            color: category.color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(category.icon, color: category.color, size: 22),
        ),
        title: Text(
          category.name,
          style: const TextStyle(
            color: AppColors.text,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
        subtitle: Text(
          category.subtitle,
          style: const TextStyle(
            color: AppColors.muted,
            fontSize: 11,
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
          'Your learning journey starts here.',
          style: TextStyle(color: AppColors.muted, fontSize: 12),
        ),
        const SizedBox(height: 25),
        Container(
          padding: const EdgeInsets.all(25),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              Container(
                height: 76,
                width: 76,
                decoration: BoxDecoration(
                  color: AppColors.soft,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Icon(
                  Icons.insights_rounded,
                  size: 38,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 19),
              const Text(
                'Your journey starts here',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 9),
              const Text(
                'As you complete learning activities, your skills, achievements and practice history can be displayed here.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.muted,
                  height: 1.6,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 22),
              FilledButton(
                onPressed: () => setState(() => selectedIndex = 1),
                child: const Text('Explore skills'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // PROFILE PAGE

  Widget buildProfilePage() {
    final user = FirebaseAuth.instance.currentUser;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 25, 20, 25),
      children: [
        const Text(
          'My Profile',
          style: TextStyle(
            color: AppColors.text,
            fontSize: 26,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 25),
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
                child: Text(
                  userName.substring(0, 1).toUpperCase(),
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 29,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(height: 13),
              Text(
                userName,
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                user?.email ?? 'Browsing as a guest',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 23),
        const Text(
          'ACCOUNT',
          style: TextStyle(
            color: AppColors.muted,
            fontSize: 11,
            letterSpacing: 1.5,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        profileOption(
          Icons.video_library_outlined,
          'My Recordings',
          'View and manage your practice videos',
              () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const MyRecordingsScreen(),
              ),
            );
          },
        ),
        profileOption(
          Icons.account_circle_outlined,
          'Account information',
          'Your registered account details',
              () => showFeatureMessage('Account information'),
        ),
        profileOption(
          Icons.notifications_none_rounded,
          'Notifications',
          'Learning reminders and updates',
              () => showFeatureMessage('Notifications'),
        ),
        profileOption(
          Icons.settings_outlined,
          'Settings',
          'Manage your preferences',
              () => showFeatureMessage('Settings'),
        ),
        const SizedBox(height: 12),
        profileOption(
          isGuest ? Icons.login_rounded : Icons.logout_rounded,
          isGuest ? 'Login / Sign Up' : 'Logout',
          isGuest ? 'Sign in to your account' : 'Sign out from your account',
          logout,
          isLogout: !isGuest,
        ),
      ],
    );
  }

  Widget profileOption(
      IconData icon,
      String title,
      String subtitle,
      VoidCallback onTap, {
        bool isLogout = false,
      }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding:
        const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        leading: Icon(
          icon,
          color: isLogout ? Colors.redAccent : AppColors.primary,
        ),
        title: Text(
          title,
          style: TextStyle(
            color: isLogout ? Colors.redAccent : AppColors.text,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(
            color: AppColors.muted,
            fontSize: 11,
          ),
        ),
        trailing: const Icon(
          Icons.chevron_right_rounded,
          color: AppColors.muted,
        ),
      ),
    );
  }
}

// --------------------------------------------------
// CATEGORY DETAIL SCREEN
// --------------------------------------------------

class CategoryDetailScreen extends StatelessWidget {
  final SkillCategory category;

  const CategoryDetailScreen({super.key, required this.category});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 220,
            backgroundColor: category.color,
            foregroundColor: Colors.white,
            title: Text(category.name),
            flexibleSpace: FlexibleSpaceBar(
              background: Center(
                child: Padding(
                  padding: const EdgeInsets.only(top: 60),
                  child: Icon(category.icon, color: Colors.white, size: 90),
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(22),
            sliver: SliverList.list(
              children: [
                Text(
                  category.subtitle,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  category.description,
                  style: const TextStyle(
                      color: AppColors.muted, height: 1.6),
                ),
                const SizedBox(height: 22),
                featureTile(
                  Icons.school_rounded,
                  'Guided Learning',
                  'Follow clear, beginner-friendly steps for each learning topic.',
                ),
                featureTile(
                  Icons.camera_alt_rounded,
                  'AI Skill Observation',
                  'Camera-based skill feedback is planned for the next development phase.',
                ),
                featureTile(
                  Icons.trending_up_rounded,
                  'Skill Improvement',
                  'Track the areas you want to practise and improve.',
                ),
                const SizedBox(height: 14),
                FilledButton(
                  style: FilledButton.styleFrom(
                      backgroundColor: category.color),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => LiveCameraScreen(
                          categoryName: category.name,
                        ),
                      ),
                    );
                  },
                  child: const Text('Start Learning'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget featureTile(IconData icon, String title, String subtitle) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, color: category.color, size: 28),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(subtitle,
                    style: const TextStyle(
                        color: AppColors.muted, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}