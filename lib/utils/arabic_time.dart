/// وقت نسبي بالعربي + تاريخ كامل.
///
/// مقصود إن الملف ده مستقل عن `intl`: عشان نعرض "قبل 5 دقائق" واسم الشهر
/// بالعربي من غير ما نحتاج تحميل locale ولا initializeDateFormatting.
class ArabicTime {
  ArabicTime._();

  static const List<String> _months = [
    'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
    'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
  ];

  /// DateTime.weekday: 1 = الاثنين ... 7 = الأحد
  static const List<String> _weekdays = [
    'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد',
  ];

  static const List<String> _monthsShort = [
    'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
    'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
  ];

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// "الآن" / "قبل 5 دقائق" / "قبل ساعتين" / "أمس" / "قبل 3 أيام" / "12 نوفمبر"
  static String relative(DateTime time, {DateTime? now}) {
    final n = now ?? DateTime.now();
    final diff = n.difference(time);

    // وقت في المستقبل (ساعة الجهاز مش مضبوطة) → نعرضه كأنه لسه وصل.
    if (diff.isNegative || diff.inSeconds < 60) return 'الآن';

    if (diff.inMinutes < 60) {
      return 'قبل ${_plural(diff.inMinutes, 'دقيقة', 'دقيقتين', 'دقائق')}';
    }

    if (_sameDay(time, n)) {
      return 'قبل ${_plural(diff.inHours, 'ساعة', 'ساعتين', 'ساعات')}';
    }

    final yesterday = DateTime(n.year, n.month, n.day).subtract(const Duration(days: 1));
    if (_sameDay(time, yesterday)) return 'أمس';

    final days = DateTime(n.year, n.month, n.day)
        .difference(DateTime(time.year, time.month, time.day))
        .inDays;
    if (days > 1 && days <= 6) {
      return 'قبل ${_plural(days, 'يوم', 'يومين', 'أيام')}';
    }

    return shortDate(time, now: n);
  }

  /// "12 نوفمبر" أو "12 نوفمبر 2025" لو سنة تانية.
  static String shortDate(DateTime time, {DateTime? now}) {
    final n = now ?? DateTime.now();
    final base = '${time.day} ${_monthsShort[time.month - 1]}';
    return time.year == n.year ? base : '$base ${time.year}';
  }

  /// "الثلاثاء 8 ديسمبر 2026 · 4:35 م"
  static String full(DateTime time) =>
      '${_weekdays[time.weekday - 1]} ${time.day} ${_months[time.month - 1]} ${time.year} · ${clock(time)}';

  /// "4:35 م"
  static String clock(DateTime time) {
    final h = time.hour % 12 == 0 ? 12 : time.hour % 12;
    final m = time.minute.toString().padLeft(2, '0');
    return '$h:$m ${time.hour < 12 ? 'ص' : 'م'}';
  }

  /// عنوان قسم اليوم في القائمة: "اليوم" / "أمس" / "قبل 3 أيام" / "12 نوفمبر"
  static String sectionTitle(DateTime time, {DateTime? now}) {
    final n = now ?? DateTime.now();
    if (_sameDay(time, n)) return 'اليوم';
    final yesterday = DateTime(n.year, n.month, n.day).subtract(const Duration(days: 1));
    if (_sameDay(time, yesterday)) return 'أمس';
    return shortDate(time, now: n);
  }

  /// مفاتيح قسم اليوم (مقارنة ثابتة بين عناصر نفس اليوم).
  static String sectionKey(DateTime time) =>
      '${time.year}-${time.month.toString().padLeft(2, '0')}-${time.day.toString().padLeft(2, '0')}';

  /// 1 → "دقيقة"، 2 → "دقيقتين"، 3-10 → "5 دقائق"، 11+ → "15 دقيقة"
  static String _plural(int n, String one, String two, String few) {
    if (n == 1) return one;
    if (n == 2) return two;
    if (n >= 3 && n <= 10) return '$n $few';
    return '$n $one';
  }
}
