
import 'package:flutter/material.dart';
import '../app_theme.dart';

// Shared authentication widgets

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
                child: Icon(
                  Icons.psychology_alt_rounded,
                  size: 42,
                  color: kTeal,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 22),
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: cBg,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(34),
                    ),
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
    prefixIcon: Icon(icon, color: kTeal),
    filled: true,
    fillColor: cCard,
    border: border(cBorder),
    enabledBorder: border(cBorder),
    focusedBorder: border(kTeal, 1.6),
  );
}

Widget orDivider() {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 18),
    child: Row(
      children: [
        Expanded(child: Divider(color: cBorder)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            'OR',
            style: TextStyle(color: cMuted, fontSize: 11),
          ),
        ),
        Expanded(child: Divider(color: cBorder)),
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
        Text(
          'Continue with Google',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );
}
