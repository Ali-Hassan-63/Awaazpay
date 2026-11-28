import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/localization/localization_service.dart';
import '../../core/utils/validators.dart';
import '../../providers/auth_provider.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_text_field.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});
  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late String _lang;

  @override
  void initState() {
    super.initState();
    final u = context.read<AuthProvider>().user!;
    _name = TextEditingController(text: u.name);
    _phone = TextEditingController(text: u.phone);
    _lang = u.language;
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final ok = await auth.updateProfile(name: _name.text.trim(), phone: PhoneUtils.normalize(_phone.text), language: _lang);
    if (!mounted) return;
    if (ok) {
      showAppSnack(context, 'profile_saved', error: false);
      context.pop();
    } else {
      showAppSnack(context, auth.errorKey ?? 'err_generic');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('edit_profile'))),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _form,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              AppTextField(controller: _name, label: context.tr('full_name'), icon: Icons.person_outline, validator: (v) => Validators.tr(context, Validators.name(v))),
              const SizedBox(height: 14),
              AppTextField(controller: TextEditingController(text: auth.user?.email), label: context.tr('email'), icon: Icons.email_outlined, readOnly: true),
              const SizedBox(height: 14),
              AppTextField(controller: _phone, label: context.tr('phone'), icon: Icons.phone_outlined, keyboardType: TextInputType.phone, validator: (v) => Validators.tr(context, Validators.phone(v))),
              const SizedBox(height: 14),
              Text(context.tr('preferred_language')),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: const [ButtonSegment(value: 'en', label: Text('English')), ButtonSegment(value: 'ur', label: Text('اردو'))],
                selected: {_lang},
                onSelectionChanged: (s) => setState(() => _lang = s.first),
              ),
              const SizedBox(height: 24),
              AppButton(label: context.tr('save'), loading: auth.loading, onPressed: _save),
            ]),
          ),
        ),
      ),
    );
  }
}
