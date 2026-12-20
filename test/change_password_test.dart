import 'package:flutter_test/flutter_test.dart';
import 'package:logistic_driverapk_flutter/models/driver.dart';
import 'package:logistic_driverapk_flutter/screens/change_password_screen.dart';

void main() {
  group('new password', () {
    test('needs 8 or more characters', () {
      expect(newPasswordProblem('short', 'short'), 'Use at least 8 characters.');
    });

    test('must be typed the same twice', () {
      expect(newPasswordProblem('long-enough-1', 'long-enough-2'), "The two passwords don't match.");
    });

    test('a good one has no problem', () {
      expect(newPasswordProblem('long-enough-1', 'long-enough-1'), isNull);
    });
  });

  test('the server asks for a new password through the driver profile', () {
    expect(Driver.fromJson({'_id': 'd1', 'name': 'A', 'mustChangePassword': true}).mustChangePassword, isTrue);
    expect(Driver.fromJson({'_id': 'd1', 'name': 'A'}).mustChangePassword, isFalse);
  });
}
