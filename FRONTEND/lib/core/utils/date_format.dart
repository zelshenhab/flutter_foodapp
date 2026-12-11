import 'package:intl/intl.dart';

import '../l10n/locale_cubit.dart';

/// Locale-aware date formatting ("9 дек. 2026, 14:30" / "9 Dec 2026, 14:30").
/// Tatar has no intl date data, so it falls back to Russian.
String _intlLocale() {
  final code = LocaleCubit.l10n.locale.languageCode;
  return code == 'tt' ? 'ru' : code;
}

String formatDate(DateTime dt) {
  try {
    return DateFormat.yMMMd(_intlLocale()).format(dt.toLocal());
  } catch (_) {
    return DateFormat('dd.MM.yyyy').format(dt.toLocal());
  }
}

String formatDateTime(DateTime dt) {
  try {
    return DateFormat.yMMMd(_intlLocale()).add_Hm().format(dt.toLocal());
  } catch (_) {
    return DateFormat('dd.MM.yyyy HH:mm').format(dt.toLocal());
  }
}

/// "Декабрь 2026" / "December 2026" — for grouping lists by month.
String formatMonthYear(DateTime dt) {
  try {
    final s = DateFormat('LLLL y', _intlLocale()).format(dt.toLocal());
    return s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
  } catch (_) {
    return DateFormat('MM.yyyy').format(dt.toLocal());
  }
}

/// "11 дек., 14:30" — day and time without the year.
String formatDayTime(DateTime dt) {
  try {
    return DateFormat.MMMd(_intlLocale()).add_Hm().format(dt.toLocal());
  } catch (_) {
    return DateFormat('dd.MM HH:mm').format(dt.toLocal());
  }
}
