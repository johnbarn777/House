import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_app/core/models/house.dart';
import 'package:flutter_app/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../demo/main.dart';

void main() {
  final signedIn = AsyncValue<User?>.data(DemoUser());
  const signedOut = AsyncValue<User?>.data(null);
  final oneHouse = AsyncValue<List<House>>.data([
    House(id: 'K7Q2XM', houseName: 'Home', members: const ['demo-ava']),
  ]);
  const noHouse = AsyncValue<List<House>>.data([]);
  const housesLoading = AsyncValue<List<House>>.loading();

  String? go(
    AsyncValue<User?> auth,
    AsyncValue<List<House>> houses,
    String to,
  ) => appRedirect(auth, houses, Uri.parse(to));

  test('signed out goes to sign-in, keeping an invite code', () {
    expect(go(signedOut, noHouse, '/today'), '/login');
    expect(go(signedOut, noHouse, '/login'), isNull);
    expect(go(signedOut, noHouse, '/join/K7Q2XM'), '/login?join=K7Q2XM');
  });

  test('signing in goes to Today, or to the invite', () {
    expect(go(signedIn, oneHouse, '/login'), '/today');
    expect(go(signedIn, oneHouse, '/login?join=K7Q2XM'), '/start?code=K7Q2XM');
  });

  test('no house sends you to Start, but Settings stays open', () {
    expect(go(signedIn, noHouse, '/today'), '/start');
    expect(go(signedIn, noHouse, '/house'), '/start');
    expect(go(signedIn, noHouse, '/start'), isNull);
    expect(go(signedIn, noHouse, '/settings'), isNull);
    expect(go(signedIn, noHouse, '/join/K7Q2XM'), isNull);
  });

  test('waits while houses load, and leaves members alone', () {
    expect(go(signedIn, housesLoading, '/today'), isNull);
    expect(go(signedIn, oneHouse, '/today'), isNull);
    expect(go(signedIn, oneHouse, '/start'), isNull, reason: 'adding a house');
  });
}
