import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/localization/localization_service.dart';
import '../../core/utils/exceptions.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/validators.dart';
import '../../models/recipient.dart';
import '../../models/transaction_model.dart';
import '../../providers/data_provider.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/payment_flow.dart';

class SendMoneyScreen extends StatefulWidget {
  const SendMoneyScreen({super.key, this.initialRecipient});
  final Recipient? initialRecipient;
  @override
  State<SendMoneyScreen> createState() => _SendMoneyScreenState();
}

class _SendMoneyScreenState extends State<SendMoneyScreen> {
  final _form = GlobalKey<FormState>();
  final _search = TextEditingController();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  String _q = '';

  @override
  void initState() {
    super.initState();
    final r = widget.initialRecipient;
    if (r != null) _pick(r);
  }

  @override
  void dispose() {
    for (final c in [_search, _name, _phone, _amount, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  void _pick(Recipient r) {
    _name.text = r.name;
    _phone.text = r.phone;
    setState(() {});
  }

  Future<void> _addRecipient() async {
    final n = TextEditingController();
    final p = TextEditingController();
    final f = GlobalKey<FormState>();
    final data = context.read<DataProvider>();
    final added = await showDialog<Recipient>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.trr('add_recipient')),
        content: Form(
          key: f,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            AppTextField(controller: n, label: ctx.trr('full_name'), icon: Icons.person_outline, validator: (v) => Validators.tr(ctx, Validators.name(v))),
            const SizedBox(height: 12),
            AppTextField(controller: p, label: ctx.trr('phone'), icon: Icons.phone_outlined, keyboardType: TextInputType.phone, validator: (v) => Validators.tr(ctx, Validators.phone(v))),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.trr('cancel'))),
          TextButton(
            onPressed: () async {
              if (!f.currentState!.validate()) return;
              try {
                final r = await data.addRecipient(n.text, p.text);
                if (ctx.mounted) Navigator.pop(ctx, r);
              } on AppException catch (e) {
                if (ctx.mounted) showAppSnack(ctx, e.key);
              }
            },
            child: Text(ctx.trr('save')),
          ),
        ],
      ),
    );
    n.dispose();
    p.dispose();
    if (added != null) _pick(added);
  }

  void _review() {
    if (!_form.currentState!.validate()) return;
    final amount = double.parse(_amount.text.replaceAll(',', '').trim());
    final phone = PhoneUtils.normalize(_phone.text);
    final name = _name.text.trim().isEmpty ? phone : _name.text.trim();
    final req = TransactionRequest(
      type: TxType.sendMoney,
      amount: amount,
      recipientName: name,
      recipientPhone: phone,
      description: _note.text.trim().isEmpty ? null : _note.text.trim(),
    );
    PaymentFlow.run(context, request: req, lines: [
      ReviewLine('type', context.trr('type_send')),
      ReviewLine('recipient', name),
      ReviewLine('phone', phone),
      ReviewLine('amount', Fmt.pkr(amount)),
      if (req.description != null) ReviewLine('description', req.description!),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<DataProvider>();
    final list = data.recipients.where((r) => r.name.toLowerCase().contains(_q.toLowerCase()) || r.phone.contains(_q)).toList();
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('send_money'))),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _form,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('${context.tr('available')}: ${Fmt.pkr(data.balance)}', style: const TextStyle(color: AppColors.textMuted)),
              const SizedBox(height: 14),
              TextField(
                controller: _search,
                onChanged: (v) => setState(() => _q = v),
                decoration: InputDecoration(hintText: context.tr('search_recipients'), prefixIcon: const Icon(Icons.search)),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 96,
                child: ListView(scrollDirection: Axis.horizontal, children: [
                  InkWell(
                    onTap: _addRecipient,
                    borderRadius: BorderRadius.circular(16),
                    child: SizedBox(
                      width: 72,
                      child: Column(children: [
                        const CircleAvatar(radius: 28, backgroundColor: AppColors.navy, child: Icon(Icons.person_add_alt_1_rounded, color: Colors.white)),
                        const SizedBox(height: 6),
                        Text(context.tr('add_new'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600), textAlign: TextAlign.center),
                      ]),
                    ),
                  ),
                  for (final r in list)
                    InkWell(
                      onTap: () => _pick(r),
                      borderRadius: BorderRadius.circular(16),
                      child: SizedBox(
                        width: 72,
                        child: Column(children: [
                          Container(
                            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: _phone.text == r.phone ? AppColors.teal : Colors.transparent, width: 3)),
                            child: AvatarCircle(name: r.name, size: 52),
                          ),
                          const SizedBox(height: 6),
                          Text(r.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                        ]),
                      ),
                    ),
                ]),
              ),
              const SizedBox(height: 14),
              AppTextField(controller: _name, label: context.tr('recipient_name'), icon: Icons.person_outline),
              const SizedBox(height: 14),
              AppTextField(controller: _phone, label: context.tr('phone'), icon: Icons.phone_outlined, hint: '03001234567', keyboardType: TextInputType.phone, validator: (v) => Validators.tr(context, Validators.phone(v))),
              const SizedBox(height: 14),
              AppTextField(
                controller: _amount, label: context.tr('amount'), icon: Icons.payments_outlined, prefixText: 'PKR ',
                keyboardType: const TextInputType.numberWithOptions(decimal: false),
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: (v) => Validators.tr(context, Validators.amount(v)),
              ),
              const SizedBox(height: 14),
              AppTextField(controller: _note, label: context.tr('description_optional'), icon: Icons.notes_rounded, maxLength: 60),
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
