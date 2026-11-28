import 'package:intl/intl.dart';

class Fmt {
  static String _n(num v) => v == v.roundToDouble()
      ? NumberFormat('#,##0').format(v)
      : NumberFormat('#,##0.00').format(v);
  static String pkr(num v) => 'PKR ${_n(v)}';
  static String spoken(num v, String lang) => lang == 'ur' ? '${_n(v)} روپے' : 'PKR ${_n(v)}';
  static String date(DateTime d) => DateFormat('dd MMM yyyy').format(d);
  static String time(DateTime d) => DateFormat('hh:mm a').format(d);
  static String dateTime(DateTime d) => '${date(d)}, ${time(d)}';
}
