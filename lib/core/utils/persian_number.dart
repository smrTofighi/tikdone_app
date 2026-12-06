/// Converts English (and Arabic-Indic) digits in [input] to Persian digits (`۰`–`۹`).
String toPersianNumber(Object input) {
  const englishDigits = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
  const arabicDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  const persianDigits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];

  var result = input.toString();
  for (var i = 0; i < persianDigits.length; i++) {
    result = result.replaceAll(englishDigits[i], persianDigits[i]);
    result = result.replaceAll(arabicDigits[i], persianDigits[i]);
  }
  return result;
}
