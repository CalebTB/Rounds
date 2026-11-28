import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// The twelve months' names in the phone's language, January first, as
/// they stand alone ("March", not "of March").
List<String> monthNames(BuildContext context) {
  final format = DateFormat.LLLL(Localizations.localeOf(context).toString());
  return [
    for (var month = 1; month <= 12; month++)
      format.format(DateTime(2000, month)),
  ];
}
