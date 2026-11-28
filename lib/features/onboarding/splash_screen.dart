import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/localization/localization_service.dart';
import '../../providers/auth_provider.dart';
import '../../providers/settings_provider.dart';
import '../../shared/widgets/awaaz_logo.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..forward();

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    final auth = context.read<AuthProvider>();
    final settings = context.read<SettingsProvider>();
    await Future.wait([Future<void>.delayed(const Duration(milliseconds: 2400)), auth.init()]);
    if (!mounted) return;
    context.go(auth.isLoggedIn ? '/home' : (settings.onboardingDone ? '/login' : '/onboarding'));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curve = CurvedAnimation(parent: _c, curve: Curves.easeOutBack);
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(colors: [AppColors.navy, Color(0xFF0B1B38)], begin: Alignment.topCenter, end: Alignment.bottomCenter),
        ),
        child: Center(
          child: FadeTransition(
            opacity: _c,
            child: ScaleTransition(
              scale: Tween(begin: 0.6, end: 1.0).animate(curve),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const AwaazLogo(size: 110),
                const SizedBox(height: 24),
                const Text('AwaazPay', style: TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
                const SizedBox(height: 8),
                Text(context.tr('tagline'), style: const TextStyle(color: Colors.white70, fontSize: 15)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
