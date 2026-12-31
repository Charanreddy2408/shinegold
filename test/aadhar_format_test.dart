import 'package:flutter_test/flutter_test.dart';
import 'package:shine_gold/shared/utils/aadhar_format.dart';

void main() {
  test('masks everything except the last 4 digits', () {
    expect(maskAadhar('123456789346'), 'XXXX XXXX 9346');
    expect(maskAadhar('1234 5678 9346'), 'XXXX XXXX 9346');
  });

  test('never shows a number too short to mask', () {
    expect(maskAadhar('9346'), 'XXXX');
    expect(maskAadhar(''), 'XXXX');
  });

  test('groups the full number in fours', () {
    expect(groupAadhar('123456789346'), '1234 5678 9346');
  });
}
