/// The ten digits of an Indian mobile number however it was typed or filled in:
/// `+91 98480 12345`, `098480 12345`. Null when there are not ten.
String? tenDigitMobile(String typed) {
  var digits = typed.replaceAll(RegExp(r'\D'), '');
  if (digits.length == 12 && digits.startsWith('91')) {
    digits = digits.substring(2);
  } else if (digits.length == 11 && digits.startsWith('0')) {
    digits = digits.substring(1);
  }
  return digits.length == 10 ? digits : null;
}
