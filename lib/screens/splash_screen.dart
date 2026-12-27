import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import 'onboarding_screen.dart';
import 'app_shell.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1200), _go);
  }

  void _go() {
    if (!mounted) return;
    final app = context.read<AppProvider>();
    final next = app.onboardingDone ? const AppShell() : const OnboardingScreen();
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => next));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(colors: [Color(0xFF2E7D6B), Color(0xFF5B8DEF)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        ),
        child: const SafeArea(child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.medication_rounded, size: 84, color: Colors.white),
            SizedBox(height: 18),
            Text('MediRemind', style: TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w800)),
            SizedBox(height: 8),
            Text('Medicine Reminder & Health Tracker', style: TextStyle(color: Colors.white70, fontSize: 15)),
            SizedBox(height: 28),
            CircularProgressIndicator(color: Colors.white),
          ],
        )),
      ),
    );
  }
}
