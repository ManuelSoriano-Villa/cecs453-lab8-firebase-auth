import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_auth_lab/widgets/auth_widgets.dart';

void main() {
  test('email validator', () {
    expect(validateEmail(''), isNotNull);
    expect(validateEmail('bad'), isNotNull);
    expect(validateEmail('student@csulb.edu'), isNull);
  });

  test('password validator', () {
    expect(validatePassword('123'), isNotNull);
    expect(validatePassword('123456'), isNull);
  });
}
