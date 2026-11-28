/// Normalisation and amount extraction for English / Urdu / Roman-Urdu speech.
class NumberParser {
  static const _urduDigits = '۰۱۲۳۴۵۶۷۸۹';
  static const _arabicDigits = '٠١٢٣٤٥٦٧٨٩';

  static const Map<String, int> _words = {
    // Urdu
    'ایک': 1, 'دو': 2, 'تین': 3, 'چار': 4, 'پانچ': 5, 'چھ': 6, 'چھے': 6, 'سات': 7,
    'آٹھ': 8, 'نو': 9, 'دس': 10, 'گیارہ': 11, 'بارہ': 12, 'تیرہ': 13, 'چودہ': 14,
    'پندرہ': 15, 'سولہ': 16, 'سترہ': 17, 'اٹھارہ': 18, 'انیس': 19, 'بیس': 20,
    'اکیس': 21, 'پچیس': 25, 'تیس': 30, 'پینتیس': 35, 'چالیس': 40, 'پینتالیس': 45,
    'پچاس': 50, 'پچپن': 55, 'ساٹھ': 60, 'پینسٹھ': 65, 'ستر': 70, 'پچھتر': 75,
    'اسی': 80, 'نوے': 90,
    // Roman Urdu (no bare "do": it collides with the verb "karo/do")
    'aik': 1, 'ek': 1, 'teen': 3, 'char': 4, 'paanch': 5, 'panch': 5, 'chay': 6,
    'saat': 7, 'aath': 8, 'nau': 9, 'das': 10, 'bees': 20, 'tees': 30, 'chalis': 40,
    'pachas': 50, 'saath': 60, 'sattar': 70, 'assi': 80, 'nabbe': 90,
    // English
    'one': 1, 'two': 2, 'three': 3, 'four': 4, 'five': 5, 'six': 6, 'seven': 7,
    'eight': 8, 'nine': 9, 'ten': 10, 'eleven': 11, 'twelve': 12, 'thirteen': 13,
    'fourteen': 14, 'fifteen': 15, 'sixteen': 16, 'seventeen': 17, 'eighteen': 18,
    'nineteen': 19, 'twenty': 20, 'thirty': 30, 'forty': 40, 'fifty': 50,
    'sixty': 60, 'seventy': 70, 'eighty': 80, 'ninety': 90,
  };

  static const Map<String, int> _mult = {
    'سو': 100, 'sau': 100, 'hundred': 100,
    'ہزار': 1000, 'hazar': 1000, 'hazaar': 1000, 'hajar': 1000, 'thousand': 1000,
    'لاکھ': 100000, 'lakh': 100000, 'lac': 100000,
  };

  static const _currency = {
    'روپے', 'روپیہ', 'روپیے', 'rupees', 'rupee', 'rs', 'pkr', 'rupay', 'rupaye',
  };

  static String normalize(String s) {
    final b = StringBuffer();
    for (final r in s.runes) {
      final c = String.fromCharCode(r);
      final u = _urduDigits.indexOf(c);
      final a = _arabicDigits.indexOf(c);
      if (u >= 0) {
        b.write(u);
      } else if (a >= 0) {
        b.write(a);
      } else {
        b.write(c);
      }
    }
    var t = b.toString().toLowerCase();
    t = t.replaceAll('ي', 'ی').replaceAll('ك', 'ک').replaceAll('ې', 'ی');
    t = t.replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '');
    t = t.replaceAll(RegExp(r'(?<=\d),(?=\d{3})'), '');
    t = t.replaceAll(RegExp(r'(?<=\d)\.\d+'), '');
    t = t.replaceAll(RegExp(r"['’]s\b"), '');
    t = t.replaceAll(RegExp(r'[،؟۔!?,;:"()\.]'), ' ');
    return t.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static List<String> tokenize(String text) =>
      normalize(text).split(' ').where((t) => t.isNotEmpty).toList();

  static bool isNumberToken(String t) =>
      RegExp(r'^\d+$').hasMatch(t) ||
      RegExp(r'^\d+k$').hasMatch(t) ||
      _words.containsKey(t) ||
      _mult.containsKey(t);

  static bool isCurrencyToken(String t) => _currency.contains(t);

  /// Extracts the most plausible rupee amount from an utterance, or null.
  static int? extractAmount(String text) {
    final tokens = tokenize(text);
    final runs = <_Run>[];
    var i = 0;
    while (i < tokens.length) {
      if (!isNumberToken(tokens[i])) {
        i++;
        continue;
      }
      var j = i;
      var total = 0, cur = 0;
      var hasDigit = false, valid = true;
      while (j < tokens.length && isNumberToken(tokens[j])) {
        final t = tokens[j];
        if (RegExp(r'^\d+$').hasMatch(t)) {
          if (t.length > 7) {
            valid = false; // phone numbers / account numbers
          } else {
            cur += int.parse(t);
            hasDigit = true;
          }
        } else if (RegExp(r'^\d+k$').hasMatch(t)) {
          cur += int.parse(t.substring(0, t.length - 1)) * 1000;
          hasDigit = true;
        } else if (_mult.containsKey(t)) {
          final m = _mult[t]!;
          if (m == 100) {
            cur = (cur == 0 ? 1 : cur) * 100;
          } else {
            total += (cur == 0 ? 1 : cur) * m;
            cur = 0;
          }
        } else {
          cur += _words[t]!;
        }
        j++;
      }
      if (valid && total + cur > 0) runs.add(_Run(total + cur, i, j - 1, hasDigit));
      i = j;
    }
    if (runs.isEmpty) return null;
    for (final r in runs) {
      final after = r.end + 1 < tokens.length && isCurrencyToken(tokens[r.end + 1]);
      final before = r.start > 0 && isCurrencyToken(tokens[r.start - 1]);
      if (after || before) return r.value;
    }
    for (final r in runs) {
      if (r.hasDigit) return r.value;
    }
    for (final r in runs) {
      // A lone trailing "دو" is the verb ("بھیج دو"), not the number 2.
      if (r.start == r.end && tokens[r.start] == 'دو' && r.end == tokens.length - 1) continue;
      return r.value;
    }
    return null;
  }
}

class _Run {
  final int value, start, end;
  final bool hasDigit;
  _Run(this.value, this.start, this.end, this.hasDigit);
}
