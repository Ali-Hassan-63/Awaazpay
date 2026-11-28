import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/localization/localization_service.dart';
import '../../core/utils/validators.dart';
import '../../providers/auth_provider.dart';
import '../../providers/settings_provider.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/awaaz_logo.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _email;
  late final TextEditingController _pass;

  @override
  void initState() {
    super.initState();
    final demoOnly = !context.read<AuthProvider>().firebaseAvailable;
    _email = TextEditingController(text: demoOnly ? AppConstants.demoEmail : '');
    _pass = TextEditingController(text: demoOnly ? AppConstants.demoPassword : '');
  }

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_form.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final ok = await auth.login(_email.text, _pass.text);
    if (!ok && mounted) showAppSnack(context, auth.errorKey ?? 'err_generic');
  }

  Future<void> _demo() async {
    final auth = context.read<AuthProvider>();
    final ok = await auth.loginDemo();
    if (!ok && mounted) showAppSnack(context, auth.errorKey ?? 'err_generic');
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final settings = context.watch<SettingsProvider>();
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _form,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: SegmentedButton<String>(
                  segments: const [ButtonSegment(value: 'en', label: Text('EN')), ButtonSegment(value: 'ur', label: Text('اردو'))],
                  selected: {settings.language},
                  onSelectionChanged: (s) => settings.setLanguage(s.first),
                ),
              ),
              const SizedBox(height: 12),
              const Center(child: AwaazLogo(size: 84)),
              const SizedBox(height: 16),
              Text(context.tr('welcome_back'), textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(context.tr('login_subtitle'), textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textMuted)),
              const SizedBox(height: 28),
              AppTextField(
                controller: _email, label: context.tr('email'), icon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress, textInputAction: TextInputAction.next,
                validator: (v) => Validators.tr(context, Validators.email(v)),
              ),
              const SizedBox(height: 14),
              AppTextField(
                controller: _pass, label: context.tr('password'), icon: Icons.lock_outline, obscure: true,
                validator: (v) => Validators.tr(context, Validators.required(v)),
              ),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(onPressed: () => context.push('/forgot'), child: Text(context.tr('forgot_password'))),
              ),
              AppButton(label: context.tr('login'), loading: auth.loading, onPressed: _login),
              const SizedBox(height: 12),
              AppButton(label: context.tr('try_demo'), icon: Icons.play_circle_outline, style: AppButtonStyle.outlined, onPressed: auth.loading ? null : _demo),
              const SizedBox(height: 16),
              AppCard(
                color: AppColors.teal.withOpacity(0.08),
                child: Text(
                  auth.firebaseAvailable ? context.tr('demo_hint_firebase') : context.tr('demo_hint_no_firebase'),
                  style: const TextStyle(fontSize: 12.5),
                ),
              ),
              const SizedBox(height: 12),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(context.tr('no_account')),
                TextButton(onPressed: () => context.push('/register'), child: Text(context.tr('register'))),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}
