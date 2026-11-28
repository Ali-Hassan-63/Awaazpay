class BillInfo {
  final String category, reference, customerName, biller;
  final double amount;
  final DateTime dueDate;
  const BillInfo({
    required this.category,
    required this.reference,
    required this.customerName,
    required this.biller,
    required this.amount,
    required this.dueDate,
  });
}
