import '../l10n/locale_cubit.dart';

// Left-to-right isolate / pop directional isolate.
final _lri = String.fromCharCode(0x2066);
final _pdi = String.fromCharCode(0x2069);

/// "12 500 ₽". [sign] ("−", "+") is put right before the digits.
///
/// In Arabic the text runs right-to-left, which would flip the parts
/// ("₽ 500 12"); the amount is wrapped in a left-to-right isolate so it
/// always reads the same as in the other languages.
String money(num v, {String sign = ''}) {
  final s = v.toStringAsFixed(0);
  final withSpaces = s.replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
    (m) => '${m[1]} ',
  );
  final text = '$sign$withSpaces ₽';
  return LocaleCubit.l10n.locale.languageCode == 'ar'
      ? '$_lri$text$_pdi'
      : text;
}
