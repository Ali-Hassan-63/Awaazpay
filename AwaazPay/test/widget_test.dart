import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:awaazpay/app.dart';
import 'package:awaazpay/core/app_dependencies.dart';
import 'package:awaazpay/core/theme/app_theme.dart';

Future<AppDependencies> deps(Map<String, Object> prefsInit) async {
  SharedPreferences.setMockInitialValues(prefsInit);
  AppTheme.useGoogleFonts = false; // no network font fetching in tests
  final prefs = await SharedPreferences.getInstance();
  final d = AppDependencies.create(prefs, firebaseAvailable: false);
  await d.auth.init();
  return d;
}

void main() {
  testWidgets('Login form shows validation errors', (tester) async {
    final d = await deps({'onboardingDone': true});
    await tester.pumpWidget(AwaazPayApp(deps: d, initialLocation: '/login'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(find.byType(TextFormField).first, 'not-an-email');
    await tester.tap(find.text('Login').last);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Enter a valid email'), findsOneWidget);
  });

  testWidgets('Bottom navigation switches between all five tabs', (tester) async {
    final d = await deps({'onboardingDone': true});
    await d.auth.loginDemo();
    await tester.pumpWidget(AwaazPayApp(deps: d, initialLocation: '/home'));
    await tester.pump(const Duration(milliseconds: 500));

    Future<void> go(String label, String expectTitle) async {
      await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(label)));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text(expectTitle), findsWidgets);
    }

    await go('Transactions', 'Search transactions');
    await go('Payments', 'Send Money');
    await go('Profile', 'Edit profile');
    await go('Voice', 'Voice Assistant');
    await go('Home', 'Wallet balance');
  });
}
