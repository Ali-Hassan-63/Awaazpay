import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/localization/localization_service.dart';
import '../../core/utils/validators.dart';
import '../../providers/auth_provider.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_text_field.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});
  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_form.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final ok = await auth.resetPassword(_email.text);
    if (!mounted) return;
    showAppSnack(context, ok ? 'reset_sent' : (auth.errorKey ?? 'err_generic'), error: !ok);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('forgot_password'))),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _form,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(context.tr('forgot_body')),
              const SizedBox(height: 20),
              AppTextField(controller: _email, label: context.tr('email'), icon: Icons.email_outlined, keyboardType: TextInputType.emailAddress, validator: (x) => Validators.tr(context, Validators.email(x))),
              const SizedBox(height: 20),
              AppButton(label: context.tr('send_reset_link'), loading: auth.loading, onPressed: _send),
              const SizedBox(height: 16),
              if (!auth.firebaseAvailable) AppCard(child: Text(context.tr('reset_demo_note'), style: const TextStyle(fontSize: 12.5))),
            ]),
          ),
        ),
      ),
    );
  }
}
