import 'package:flutter/material.dart';
import 'package:flutter_app/core/providers/auth_provider.dart';
import 'package:flutter_app/core/services/auth_repository.dart';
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

  Future<void> pumpLogin(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(mockAuthRepository),
        ],
        child: const MaterialApp(home: LoginScreen()),
      ),
    );
    // Splash delay + logo animation.
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('shows the login form after the splash', (tester) async {
    await pumpLogin(tester);

    expect(find.text('WELCOME ABOARD!'), findsOneWidget);
    expect(find.text('EMAIL'), findsOneWidget);
    expect(find.text('PASSWORD'), findsOneWidget);
    expect(find.text('BOARD SHIP'), findsOneWidget);
    expect(find.text('Forgot password?'), findsOneWidget);
    expect(find.text('Sign in with Google'), findsOneWidget);
  });

  testWidgets('toggles between log in and sign up', (tester) async {
    await pumpLogin(tester);

    await tester.tap(find.text('NEW RECRUIT? SIGN UP!'));
    await tester.pump();

    expect(find.text('JOIN THE CREW!'), findsOneWidget);
    expect(find.text('SIGN ARTICLES'), findsOneWidget);
    expect(find.text('Forgot password?'), findsNothing);
  });

  testWidgets('empty form shows a hint and does not call auth', (
    tester,
  ) async {
    await pumpLogin(tester);

    await tester.tap(find.text('BOARD SHIP'));
    await tester.pump();

    expect(find.text('Enter your email and password.'), findsOneWidget);
    verifyNever(mockAuthRepository.signInWithEmailAndPassword(any, any));
  });

  testWidgets('submits email and password', (tester) async {
    when(
      mockAuthRepository.signInWithEmailAndPassword(any, any),
    ).thenAnswer((_) async => null);
    await pumpLogin(tester);

    await tester.enterText(find.byType(TextField).at(0), ' a@b.co ');
    await tester.enterText(find.byType(TextField).at(1), 'secret1');
    await tester.tap(find.text('BOARD SHIP'));
    await tester.pump();

    verify(
      mockAuthRepository.signInWithEmailAndPassword('a@b.co', 'secret1'),
    ).called(1);
  });

  testWidgets('forgot password sends a reset email', (tester) async {
    when(
      mockAuthRepository.sendPasswordResetEmail(any),
    ).thenAnswer((_) async {});
    await pumpLogin(tester);

    await tester.enterText(find.byType(TextField).at(0), 'a@b.co');
    await tester.tap(find.text('Forgot password?'));
    await tester.pump();

    verify(mockAuthRepository.sendPasswordResetEmail('a@b.co')).called(1);
    expect(find.text('Password reset email sent to a@b.co'), findsOneWidget);
  });
}
