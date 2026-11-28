import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_colors.dart';
import '../../core/localization/localization_service.dart';
import '../../core/utils/exceptions.dart';
import '../../models/transaction_model.dart';
import 'app_button.dart';

/// 4-digit PIN box. PINs are always typed on screen, never spoken.
class PinEntry extends StatefulWidget {
  const PinEntry({super.key, required this.onSubmit});
  final Future<void> Function(String pin) onSubmit;
  @override
  State<PinEntry> createState() => _PinEntryState();
}

class _PinEntryState extends State<PinEntry> {
  final _c = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _go() async {
    if (_c.text.length != 4) {
      setState(() => _error = 'val_pin_invalid');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await widget.onSubmit(_c.text);
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.key);
      _c.clear();
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'err_generic');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Text(context.tr('enter_pin'), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 4),
      Text(context.tr('enter_pin_hint'), textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
      const SizedBox(height: 14),
      Semantics(
        label: context.tr('enter_pin'),
        child: TextField(
          controller: _c,
          autofocus: true,
          obscureText: true,
          maxLength: 4,
          textAlign: TextAlign.center,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          style: const TextStyle(fontSize: 30, letterSpacing: 16, fontWeight: FontWeight.w700),
          decoration: const InputDecoration(counterText: ''),
          onSubmitted: (_) => _go(),
        ),
      ),
      if (_error != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(context.tr(_error!), textAlign: TextAlign.center, style: const TextStyle(color: AppColors.error)),
        ),
      const SizedBox(height: 14),
      AppButton(label: context.tr('confirm'), loading: _loading, onPressed: _go, icon: Icons.lock_outline),
    ]);
  }
}

class PinDialog {
  /// Returns TransactionModel on success, AppException on a non-PIN failure
  /// (e.g. insufficient balance), or null if the user cancelled.
  static Future<Object?> show(BuildContext context, Future<TransactionModel> Function(String pin) onVerify) {
    return showDialog<Object?>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: IconButton(tooltip: ctx.trr('cancel'), icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx, null)),
            ),
            PinEntry(onSubmit: (pin) async {
              try {
                final tx = await onVerify(pin);
                if (ctx.mounted) Navigator.pop(ctx, tx);
              } on AppException catch (e) {
                if (e.key == 'err_wrong_pin' || e.key == 'err_pin_locked') rethrow;
                if (ctx.mounted) Navigator.pop(ctx, e);
              }
            }),
          ]),
        ),
      ),
    );
  }
}
