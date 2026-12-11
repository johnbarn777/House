import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The Firestore every repository and screen reads and writes. Tests and
/// demo mode (`demo/main.dart`) swap in an in-memory fake here, so nothing
/// should call `FirebaseFirestore.instance` directly.
final firestoreProvider = Provider<FirebaseFirestore>(
  (ref) => FirebaseFirestore.instance,
);
