/// `Good (Minor issues, full growth)` as `Good` and what stood in brackets, so
/// the explanation can be set quietly under the answer.
(String, String?) splitAside(String text) {
  final match = RegExp(r'^(.+?)\s*\(([^()]+)\)$').firstMatch(text.trim());
  return match == null
      ? (text.trim(), null)
      : (match.group(1)!, match.group(2)!.trim());
}
