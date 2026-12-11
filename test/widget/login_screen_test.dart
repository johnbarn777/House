import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_app/core/providers/auth_provider.dart';
import 'package:flutter_app/core/services/auth_repository.dart';
import 'package:flutter_app/core/theme/app_theme.dart';
import 'package:flutter_app/features/auth/screens/login_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';

import 'login_screen_test.mocks.dart';

@GenerateMocks([AuthRepository])
void main() {
  late MockAuthRepository mockAuthRepository;

  setUp(() {
    mockAuthRepository = MockAuthRepository();
  });

  Future<void> pumpLogin(WidgetTester tester, {bool email = true}) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(mockAuthRepository),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const LoginScreen()),
      ),
    );
    await tester.pumpAndSettle();
    if (email) {
      await tester.tap(find.text('Use email instead'));
      await tester.pumpAndSettle();
    }
  }

  testWidgets('opens on sign-in buttons, with email one tap away', (
    tester,
  ) async {
    await pumpLogin(tester, email: false);

    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Use email instead'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);

    await tester.tap(find.text('Use email instead'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in with email'), findsOneWidget);
    expect(find.text('Forgot password?'), findsOneWidget);

    await tester.tap(find.text('Other ways to sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Continue with Google'), findsOneWidget);
  });

  testWidgets('google button signs in with Google', (tester) async {
    when(mockAuthRepository.signInWithGoogle()).thenAnswer((_) async => null);
    await pumpLogin(tester, email: false);

    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();

    verify(mockAuthRepository.signInWithGoogle()).called(1);
  });

  testWidgets('toggles between sign in and create account', (tester) async {
    await pumpLogin(tester);

    await tester.tap(find.text('Create an account'));
    await tester.pumpAndSettle();

    expect(find.text('Create your account'), findsOneWidget);
    expect(find.text('Create account'), findsOneWidget);
    expect(find.text('Forgot password?'), findsNothing);
  });

  testWidgets('empty form shows a hint and does not call auth', (tester) async {
    await pumpLogin(tester);

    await tester.tap(find.text('Sign in'));
    await tester.pump();

    expect(find.text('Enter your email and password.'), findsOneWidget);
    verifyNever(mockAuthRepository.signInWithEmailAndPassword(any, any));
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('submits email and password', (tester) async {
    when(
      mockAuthRepository.signInWithEmailAndPassword(any, any),
    ).thenAnswer((_) async => null);
    await pumpLogin(tester);

    await tester.enterText(
      find.byKey(const ValueKey('email-field')),
      ' a@b.co ',
    );
    await tester.enterText(
      find.byKey(const ValueKey('password-field')),
      'secret1',
    );
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    verify(
      mockAuthRepository.signInWithEmailAndPassword('a@b.co', 'secret1'),
    ).called(1);
  });

  testWidgets('a failed sign-in shows a friendly error', (tester) async {
    when(
      mockAuthRepository.signInWithEmailAndPassword(any, any),
    ).thenThrow(FirebaseAuthException(code: 'wrong-password'));
    await pumpLogin(tester);

    await tester.enterText(find.byKey(const ValueKey('email-field')), 'a@b.co');
    await tester.enterText(
      find.byKey(const ValueKey('password-field')),
      'nope',
    );
    await tester.tap(find.text('Sign in'));
    await tester.pump();

    expect(find.text('Email or password is incorrect.'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('forgot password sends a reset email', (tester) async {
    when(
      mockAuthRepository.sendPasswordResetEmail(any),
    ).thenAnswer((_) async {});
    await pumpLogin(tester);

    await tester.enterText(find.byKey(const ValueKey('email-field')), 'a@b.co');
    await tester.tap(find.text('Forgot password?'));
    await tester.pump();

    verify(mockAuthRepository.sendPasswordResetEmail('a@b.co')).called(1);
    expect(find.text('Password reset email sent to a@b.co'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });
}
