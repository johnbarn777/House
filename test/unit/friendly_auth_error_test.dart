import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_app/core/services/auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('maps common Firebase codes to plain messages', () {
    expect(
      friendlyAuthError(FirebaseAuthException(code: 'invalid-credential')),
      'Email or password is incorrect.',
    );
    expect(
      friendlyAuthError(FirebaseAuthException(code: 'email-already-in-use')),
      contains('already exists'),
    );
  });

  test('falls back for unknown errors', () {
    expect(
      friendlyAuthError(Exception('boom')),
      'Something went wrong. Please try again.',
    );
  });
}
