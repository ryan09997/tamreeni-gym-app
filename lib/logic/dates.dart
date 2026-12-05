/// أدوات التواريخ. الأسبوع يبدأ الأحد (كما في السعودية).
String ymd(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime parseYmd(String s) {
  final p = s.split('-').map(int.parse).toList();
  return DateTime(p[0], p[1], p[2]);
}

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// بداية الأسبوع (الأحد) لتاريخ معيّن.
DateTime weekStartSunday(DateTime d) {
  final day = dateOnly(d);
  final back = day.weekday % 7; // الأحد=0، الاثنين=1 ... السبت=6
  return day.subtract(Duration(days: back));
}

const weekdayNamesAr = {
  DateTime.sunday: 'الأحد',
  DateTime.monday: 'الاثنين',
  DateTime.tuesday: 'الثلاثاء',
  DateTime.wednesday: 'الأربعاء',
  DateTime.thursday: 'الخميس',
  DateTime.friday: 'الجمعة',
  DateTime.saturday: 'السبت',
};

const _monthsAr = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
];

/// "5 ديسمبر"
String dayMonthAr(DateTime d) => '${d.day} ${_monthsAr[d.month - 1]}';
