import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../features/authentication/forgot_password_screen.dart';
import '../../features/authentication/login_screen.dart';
import '../../features/authentication/register_screen.dart';
import '../../features/bill_payment/bill_payment_screen.dart';
import '../../features/dashboard/dashboard_screen.dart';
import '../../features/dashboard/main_shell.dart';
import '../../features/dashboard/notifications_screen.dart';
import '../../features/dashboard/payments_screen.dart';
import '../../features/mobile_recharge/mobile_recharge_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/onboarding/splash_screen.dart';
import '../../features/profile/change_password_screen.dart';
import '../../features/profile/change_pin_screen.dart';
import '../../features/profile/edit_profile_screen.dart';
import '../../features/profile/info_screens.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/send_money/send_money_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/transactions/transaction_detail_screen.dart';
import '../../features/transactions/transactions_screen.dart';
import '../../features/voice_assistant/voice_screen.dart';
import '../../models/recipient.dart';
import '../../providers/auth_provider.dart';
import '../../providers/settings_provider.dart';

class AppRouter {
  static const _open = {'/', '/onboarding', '/login', '/register', '/forgot'};
  static const _authOnly = {'/onboarding', '/login', '/register', '/forgot'};

  static GoRouter create({
    required AuthProvider auth,
    required SettingsProvider settings,
    String initialLocation = '/',
  }) {
    return GoRouter(
      initialLocation: initialLocation,
      refreshListenable: Listenable.merge([auth, settings]),
      redirect: (context, state) {
        final loc = state.matchedLocation;
        if (!auth.initialized) return loc == '/' ? null : '/';
        if (!auth.isLoggedIn && !_open.contains(loc)) {
          return settings.onboardingDone ? '/login' : '/onboarding';
        }
        if (auth.isLoggedIn && _authOnly.contains(loc)) return '/home';
        return null;
      },
      routes: [
        GoRoute(path: '/', builder: (_, __) => const SplashScreen()),
        GoRoute(path: '/onboarding', builder: (_, __) => const OnboardingScreen()),
        GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
        GoRoute(path: '/register', builder: (_, __) => const RegisterScreen()),
        GoRoute(path: '/forgot', builder: (_, __) => const ForgotPasswordScreen()),
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) => MainShell(shell: shell),
          branches: [
            StatefulShellBranch(routes: [GoRoute(path: '/home', builder: (_, __) => const DashboardScreen())]),
            StatefulShellBranch(routes: [GoRoute(path: '/transactions', builder: (_, __) => const TransactionsScreen())]),
            StatefulShellBranch(routes: [GoRoute(path: '/voice', builder: (_, __) => const VoiceScreen())]),
            StatefulShellBranch(routes: [GoRoute(path: '/payments', builder: (_, __) => const PaymentsScreen())]),
            StatefulShellBranch(routes: [GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen())]),
          ],
        ),
        GoRoute(path: '/send-money', builder: (_, s) => SendMoneyScreen(initialRecipient: s.extra is Recipient ? s.extra as Recipient : null)),
        GoRoute(path: '/bills', builder: (_, __) => const BillPaymentScreen()),
        GoRoute(path: '/recharge', builder: (_, __) => const MobileRechargeScreen()),
        GoRoute(
          path: '/transaction/:id',
          builder: (_, s) => TransactionDetailScreen(id: s.pathParameters['id']!, justPaid: s.extra == true),
        ),
        GoRoute(path: '/notifications', builder: (_, __) => const NotificationsScreen()),
        GoRoute(path: '/settings', builder: (_, __) => const SettingsScreen()),
        GoRoute(path: '/edit-profile', builder: (_, __) => const EditProfileScreen()),
        GoRoute(path: '/change-password', builder: (_, __) => const ChangePasswordScreen()),
        GoRoute(path: '/change-pin', builder: (_, __) => const ChangePinScreen()),
        GoRoute(path: '/help', builder: (_, __) => const HelpScreen()),
        GoRoute(path: '/about', builder: (_, __) => const AboutScreen()),
      ],
    );
  }
}
