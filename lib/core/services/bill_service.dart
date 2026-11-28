import '../../models/bill_info.dart';

/// Simulated biller directory. All data is fictional demo data.
class BillService {
  static const _data = <String, List<List<Object>>>{
    'electricity': [
      ['11223344556677', 'Ahmed Khan', 'LESCO (Simulated)', 4850.0],
      ['22334455667788', 'Sara Malik', 'LESCO (Simulated)', 7320.0],
    ],
    'gas': [
      ['5566778899', 'Ahmed Khan', 'SNGPL (Simulated)', 1920.0],
      ['6677889900', 'Ali Raza', 'SNGPL (Simulated)', 2480.0],
    ],
    'water': [
      ['9900112233', 'Ahmed Khan', 'WASA (Simulated)', 650.0],
      ['1122334455', 'Usman Tariq', 'WASA (Simulated)', 890.0],
    ],
    'internet': [
      ['7788990011', 'Ahmed Khan', 'FiberNet (Simulated)', 2999.0],
      ['8899001122', 'Sara Malik', 'FiberNet (Simulated)', 1999.0],
    ],
  };

  static BillInfo? lookup(String category, String reference) {
    final list = _data[category];
    if (list == null) return null;
    final ref = reference.replaceAll(RegExp(r'\s'), '');
    for (final r in list) {
      if (r[0] == ref) return _make(category, r);
    }
    return null;
  }

  /// The signed-in demo user's own linked bill for a category.
  static BillInfo? linked(String category) {
    final list = _data[category];
    return (list == null || list.isEmpty) ? null : _make(category, list.first);
  }

  static List<String> sampleReferences(String category) =>
      (_data[category] ?? []).map((r) => r[0] as String).toList();

  static BillInfo _make(String category, List<Object> r) => BillInfo(
        category: category,
        reference: r[0] as String,
        customerName: r[1] as String,
        biller: r[2] as String,
        amount: r[3] as double,
        dueDate: DateTime.now().add(const Duration(days: 7)),
      );
}
