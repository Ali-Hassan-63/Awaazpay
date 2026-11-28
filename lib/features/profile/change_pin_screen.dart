import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/localization/localization_service.dart';
import '../../core/utils/exceptions.dart';
import '../../core/utils/validators.dart';
import '../../providers/data_provider.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_text_field.dart';

class ChangePinScreen extends StatefulWidget {
  const ChangePinScreen({super.key});
  @override
  State<ChangePinScreen> createState() => _ChangePinScreenState();
}

class _ChangePinScreenState extends State<ChangePinScreen> {
  final _form = GlobalKey<FormState>();
  final _cur = TextEditingController();
  final _new = TextEditingController();
  final _new2 = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _cur.dispose();
    _new.dispose();
    _new2.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await context.read<DataProvider>().changePin(_cur.text, _new.text);
      if (!mounted) return;
      showAppSnack(context, 'pin_changed', error: false);
      context.pop();
    } on AppException catch (e) {
      if (mounted) showAppSnack(context, e.key);
    } catch (_) {
      if (mounted) showAppSnack(context, 'err_generic');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    String? v(String? k) => Validators.tr(context, k);
    final digits = [FilteringTextInputFormatter.digitsOnly];
    Widget pin(TextEditingController c, String label, String? Function(String?) val) => AppTextField(
          controller: c, label: label, icon: Icons.pin_outlined, obscure: true, maxLength: 4,
          keyboardType: TextInputType.number, inputFormatters: digits, validator: val,
        );
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('change_pin'))),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _form,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              pin(_cur, context.tr('current_pin'), (x) => v(Validators.pin(x))),
              const SizedBox(height: 14),
              pin(_new, context.tr('new_pin'), (x) => v(Validators.pin(x))),
              const SizedBox(height: 14),
              pin(_new2, context.tr('confirm_pin'), (x) => v(Validators.matches(x, _new.text))),
              const SizedBox(height: 24),
              AppButton(label: context.tr('save'), loading: _loading, onPressed: _save),
            ]),
          ),
        ),
      ),
    );
  }
}
