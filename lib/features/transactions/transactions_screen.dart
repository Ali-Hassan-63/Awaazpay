import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/localization/localization_service.dart';
import '../../models/transaction_model.dart';
import '../../providers/data_provider.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/tx_tile.dart';

/// Pure filtering logic (unit-tested).
List<TransactionModel> filterTransactions(
  List<TransactionModel> all, {
  String query = '',
  TxType? type,
  TxStatus? status,
  int? days,
}) {
  final q = query.trim().toLowerCase();
  final cutoff = days == null ? null : DateTime.now().subtract(Duration(days: days));
  return all.where((t) {
    if (type != null && t.type != type) return false;
    if (status != null && t.status != status) return false;
    if (cutoff != null && t.timestamp.isBefore(cutoff)) return false;
    if (q.isNotEmpty) {
      final hay = '${t.id} ${t.reference} ${t.recipientName} ${t.recipientPhone ?? ''} ${t.amount.toStringAsFixed(0)} ${t.description ?? ''}'.toLowerCase();
      if (!hay.contains(q)) return false;
    }
    return true;
  }).toList();
}

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});
  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  String _query = '';
  TxType? _type;
  TxStatus? _status;
  int? _days;

  @override
  Widget build(BuildContext context) {
    final all = context.watch<DataProvider>().transactions;
    final list = filterTransactions(all, query: _query, type: _type, status: _status, days: _days);
    final filtersActive = _status != null || _days != null;

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('nav_transactions'))),
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: Row(children: [
              Expanded(
                child: TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(hintText: context.tr('search_transactions'), prefixIcon: const Icon(Icons.search)),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                tooltip: context.tr('filters'),
                onPressed: _openFilters,
                icon: Badge(isLabelVisible: filtersActive, smallSize: 8, child: const Icon(Icons.tune_rounded)),
              ),
            ]),
          ),
          SizedBox(
            height: 44,
            child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), children: [
              _chip(context.tr('all'), _type == null, () => setState(() => _type = null)),
              for (final t in TxType.values) _chip(context.tr(t.labelKey), _type == t, () => setState(() => _type = t)),
            ]),
          ),
          Expanded(
            child: list.isEmpty
                ? Center(child: EmptyState(icon: Icons.receipt_long_outlined, message: context.tr('no_transactions_match')))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    itemCount: list.length,
                    itemBuilder: (_, i) => TxTile(tx: list[i]),
                  ),
          ),
        ]),
      ),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: ChoiceChip(label: Text(label), selected: selected, onSelected: (_) => onTap(), selectedColor: AppColors.teal.withOpacity(0.25)),
      );

  void _openFilters() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          Widget group(String title, List<Widget> chips) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(padding: const EdgeInsets.only(top: 12, bottom: 6), child: Text(title, style: const TextStyle(fontWeight: FontWeight.w700))),
                Wrap(spacing: 8, runSpacing: 4, children: chips),
              ]);
          ChoiceChip sc(String l, bool sel, VoidCallback f) => ChoiceChip(label: Text(l), selected: sel, onSelected: (_) { f(); setSheet(() {}); setState(() {}); });
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(context.tr('filters'), style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                group(context.tr('status'), [
                  sc(context.tr('all'), _status == null, () => _status = null),
                  for (final s in TxStatus.values) sc(context.tr(s.labelKey), _status == s, () => _status = s),
                ]),
                group(context.tr('date'), [
                  sc(context.tr('any_time'), _days == null, () => _days = null),
                  sc(context.tr('today'), _days == 1, () => _days = 1),
                  sc(context.tr('last_7_days'), _days == 7, () => _days = 7),
                  sc(context.tr('last_30_days'), _days == 30, () => _days = 30),
                ]),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(onPressed: () => Navigator.pop(ctx), child: Text(context.tr('apply'))),
                ),
              ]),
            ),
          );
        },
      ),
    );
  }
}
