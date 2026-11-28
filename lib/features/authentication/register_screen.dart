import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/localization/localization_service.dart';
import '../../core/utils/validators.dart';
import '../../providers/auth_provider.dart';
import '../../providers/settings_provider.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_text_field.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _pass = TextEditingController();
  final _pass2 = TextEditingController();
  final _pin = TextEditingController();
  final _pin2 = TextEditingController();

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _pass, _pass2, _pin, _pin2]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final ok = await auth.register(
      name: _name.text, email: _email.text, phone: PhoneUtils.normalize(_phone.text),
      password: _pass.text, pin: _pin.text,
    );
    if (!mounted) return;
    if (!ok) showAppSnack(context, auth.errorKey ?? 'err_generic'); // success -> router redirects to /home
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final settings = context.watch<SettingsProvider>();
    String? v(String? k) => Validators.tr(context, k);
    final digits = [FilteringTextInputFormatter.digitsOnly];
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('create_account'))),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _form,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              AppTextField(controller: _name, label: context.tr('full_name'), icon: Icons.person_outline, textInputAction: TextInputAction.next, validator: (x) => v(Validators.name(x))),
              const SizedBox(height: 14),
              AppTextField(controller: _email, label: context.tr('email'), icon: Icons.email_outlined, keyboardType: TextInputType.emailAddress, validator: (x) => v(Validators.email(x))),
              const SizedBox(height: 14),
              AppTextField(controller: _phone, label: context.tr('phone'), icon: Icons.phone_outlined, keyboardType: TextInputType.phone, hint: '03001234567', validator: (x) => v(Validators.phone(x))),
              const SizedBox(height: 14),
              AppTextField(controller: _pass, label: context.tr('password'), icon: Icons.lock_outline, obscure: true, validator: (x) => v(Validators.password(x))),
              const SizedBox(height: 14),
              AppTextField(controller: _pass2, label: context.tr('confirm_password'), icon: Icons.lock_outline, obscure: true, validator: (x) => v(Validators.matches(x, _pass.text))),
              const SizedBox(height: 14),
              AppTextField(controller: _pin, label: context.tr('create_pin'), icon: Icons.pin_outlined, obscure: true, maxLength: 4, keyboardType: TextInputType.number, inputFormatters: digits, validator: (x) => v(Validators.pin(x))),
              const SizedBox(height: 14),
              AppTextField(controller: _pin2, label: context.tr('confirm_pin'), icon: Icons.pin_outlined, obscure: true, maxLength: 4, keyboardType: TextInputType.number, inputFormatters: digits, validator: (x) => v(Validators.matches(x, _pin.text))),
              const SizedBox(height: 14),
              Text(context.tr('preferred_language')),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: const [ButtonSegment(value: 'en', label: Text('English')), ButtonSegment(value: 'ur', label: Text('اردو'))],
                selected: {settings.language},
                onSelectionChanged: (s) => settings.setLanguage(s.first),
              ),
              const SizedBox(height: 14),
              const SimulatedBanner(),
              const SizedBox(height: 18),
              AppButton(label: context.tr('create_account'), loading: auth.loading, onPressed: _submit),
            ]),
          ),
        ),
      ),
    );
  }
}
