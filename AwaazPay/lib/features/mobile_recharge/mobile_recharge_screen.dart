import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/localization/localization_service.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/validators.dart';
import '../../models/transaction_model.dart';
import '../../providers/auth_provider.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/payment_flow.dart';

class MobileRechargeScreen extends StatefulWidget {
  const MobileRechargeScreen({super.key});
  @override
  State<MobileRechargeScreen> createState() => _MobileRechargeScreenState();
}

class _MobileRechargeScreenState extends State<MobileRechargeScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _phone;
  final _amount = TextEditingController();
  String? _network;

  @override
  void initState() {
    super.initState();
    final p = context.read<AuthProvider>().user?.phone ?? '';
    _phone = TextEditingController(text: p);
    _network = PhoneUtils.networkOf(p);
  }

  @override
  void dispose() {
    _phone.dispose();
    _amount.dispose();
    super.dispose();
  }

  void _review() {
    if (!_form.currentState!.validate()) return;
    if (_network == null) {
      showAppSnack(context, 'err_network_invalid');
      return;
    }
    final phone = PhoneUtils.normalize(_phone.text);
    final amount = double.parse(_amount.text.trim());
    final req = TransactionRequest(
      type: TxType.mobileRecharge,
      amount: amount,
      recipientName: phone,
      recipientPhone: phone,
      meta: {'network': _network!},
    );
    PaymentFlow.run(context, request: req, lines: [
      ReviewLine('type', context.trr('type_recharge')),
      ReviewLine('phone', phone),
      ReviewLine('network', context.trr('net_$_network')),
      ReviewLine('amount', Fmt.pkr(amount)),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('recharge'))),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _form,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              AppTextField(
                controller: _phone, label: context.tr('mobile_number'), icon: Icons.phone_android_rounded,
                keyboardType: TextInputType.phone, hint: '03001234567',
                onChanged: (v) => setState(() => _network = PhoneUtils.networkOf(v) ?? _network),
                validator: (v) => Validators.tr(context, Validators.phone(v)),
              ),
              const SizedBox(height: 18),
              Text(context.tr('select_network'), style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final n in AppConstants.networks)
                  ChoiceChip(
                    label: Padding(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6), child: Text(context.tr('net_$n'), style: const TextStyle(fontWeight: FontWeight.w700))),
                    selected: _network == n,
                    selectedColor: AppColors.teal.withOpacity(0.25),
                    onSelected: (_) => setState(() => _network = n),
                  ),
              ]),
              const SizedBox(height: 18),
              Text(context.tr('select_amount'), style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final a in AppConstants.rechargeAmounts)
                  ChoiceChip(
                    label: Padding(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6), child: Text('$a')),
                    selected: _amount.text == '$a',
                    selectedColor: AppColors.teal.withOpacity(0.25),
                    onSelected: (_) => setState(() => _amount.text = '$a'),
                  ),
              ]),
              const SizedBox(height: 14),
              AppTextField(
                controller: _amount, label: context.tr('amount'), icon: Icons.payments_outlined, prefixText: 'PKR ',
                keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (_) => setState(() {}),
                validator: (v) => Validators.tr(context, Validators.amount(v, max: 5000)),
              ),
              const SizedBox(height: 14),
              const SimulatedBanner(),
              const SizedBox(height: 18),
              AppButton(label: context.tr('review'), icon: Icons.fact_check_outlined, onPressed: _review),
            ]),
          ),
        ),
      ),
    );
  }
}
