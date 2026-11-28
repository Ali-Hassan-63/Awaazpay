import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/localization/localization_service.dart';
import '../../core/utils/validators.dart';
import '../../providers/auth_provider.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_text_field.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});
  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _cur = TextEditingController();
  final _new = TextEditingController();
  final _new2 = TextEditingController();

  @override
  void dispose() {
    _cur.dispose();
    _new.dispose();
    _new2.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final ok = await auth.changePassword(_cur.text, _new.text);
    if (!mounted) return;
    if (ok) {
      showAppSnack(context, 'password_changed', error: false);
      context.pop();
    } else {
      showAppSnack(context, auth.errorKey ?? 'err_generic');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    String? v(String? k) => Validators.tr(context, k);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('change_password'))),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _form,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              AppTextField(controller: _cur, label: context.tr('current_password'), icon: Icons.lock_outline, obscure: true, validator: (x) => v(Validators.required(x))),
              const SizedBox(height: 14),
              AppTextField(controller: _new, label: context.tr('new_password'), icon: Icons.lock_reset, obscure: true, validator: (x) => v(Validators.password(x))),
              const SizedBox(height: 14),
              AppTextField(controller: _new2, label: context.tr('confirm_password'), icon: Icons.lock_reset, obscure: true, validator: (x) => v(Validators.matches(x, _new.text))),
              const SizedBox(height: 24),
              AppButton(label: context.tr('save'), loading: auth.loading, onPressed: _save),
            ]),
          ),
        ),
      ),
    );
  }
}
