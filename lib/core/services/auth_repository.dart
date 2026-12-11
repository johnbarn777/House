import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Which sign-in method the current account uses. Drives how we re-authenticate
/// before sensitive operations such as account deletion.
enum AuthMethod { password, google, apple, unknown }

class AuthRepository {
  final FirebaseAuth _firebaseAuth;
  final GoogleSignIn _googleSignIn;

  AuthRepository({FirebaseAuth? firebaseAuth, GoogleSignIn? googleSignIn})
    : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance,
      _googleSignIn = googleSignIn ?? GoogleSignIn();

  Stream<User?> get authStateChanges => _firebaseAuth.authStateChanges();

  User? get currentUser => _firebaseAuth.currentUser;

  Future<User?> signInWithEmailAndPassword(
    String email,
    String password,
  ) async {
    final userCredential = await _firebaseAuth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    return userCredential.user;
  }

  Future<User?> createUserWithEmailAndPassword(
    String email,
    String password,
  ) async {
    final userCredential = await _firebaseAuth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    return userCredential.user;
  }

  Future<User?> signInWithGoogle() async {
    final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
    if (googleUser == null) return null;

    final GoogleSignInAuthentication googleAuth =
        await googleUser.authentication;

    final AuthCredential credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    final UserCredential userCredential = await _firebaseAuth
        .signInWithCredential(credential);
    return userCredential.user;
  }

  Future<User?> signInWithApple() async {
    final provider = AppleAuthProvider()
      ..addScope('email')
      ..addScope('name');
    final userCredential = await _firebaseAuth.signInWithProvider(provider);
    return userCredential.user;
  }

  Future<void> sendPasswordResetEmail(String email) {
    return _firebaseAuth.sendPasswordResetEmail(email: email);
  }

  AuthMethod get currentAuthMethod {
    final providers =
        currentUser?.providerData.map((p) => p.providerId).toSet() ?? {};
    if (providers.contains('apple.com')) return AuthMethod.apple;
    if (providers.contains('google.com')) return AuthMethod.google;
    if (providers.contains('password')) return AuthMethod.password;
    return AuthMethod.unknown;
  }

  /// Re-authenticates the current user so that Firebase allows deletion.
  /// For Apple accounts this also revokes the Sign in with Apple token,
  /// which Apple requires when an account is deleted.
  /// Returns false if the user cancelled.
  Future<bool> reauthenticateForDeletion({String? password}) async {
    final user = currentUser;
    if (user == null) return false;

    switch (currentAuthMethod) {
      case AuthMethod.apple:
        final credential = await user.reauthenticateWithProvider(
          AppleAuthProvider(),
        );
        final authCode = credential.additionalUserInfo?.authorizationCode;
        if (authCode != null) {
          await _firebaseAuth.revokeTokenWithAuthorizationCode(authCode);
        }
        return true;
      case AuthMethod.google:
        final googleUser = await _googleSignIn.signIn();
        if (googleUser == null) return false;
        final googleAuth = await googleUser.authentication;
        await user.reauthenticateWithCredential(
          GoogleAuthProvider.credential(
            accessToken: googleAuth.accessToken,
            idToken: googleAuth.idToken,
          ),
        );
        return true;
      case AuthMethod.password:
        if (password == null || user.email == null) return false;
        await user.reauthenticateWithCredential(
          EmailAuthProvider.credential(email: user.email!, password: password),
        );
        return true;
      case AuthMethod.unknown:
        return true;
    }
  }

  Future<void> deleteCurrentUser() async {
    await currentUser?.delete();
    await _googleSignIn.signOut();
  }

  Future<void> signOut() async {
    await Future.wait([_firebaseAuth.signOut(), _googleSignIn.signOut()]);
  }
}

/// Turns Firebase auth errors into short messages a person can act on.
String friendlyAuthError(Object error) {
  if (error is FirebaseAuthException) {
    switch (error.code) {
      case 'invalid-email':
        return 'That email address looks wrong.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email or password is incorrect.';
      case 'email-already-in-use':
        return 'An account already exists for that email. Try logging in.';
      case 'weak-password':
        return 'Password must be at least 6 characters.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'No connection. Check your internet and try again.';
      case 'requires-recent-login':
        return 'Please sign in again to continue.';
      case 'canceled':
      case 'web-context-canceled':
        return 'Sign-in was cancelled.';
      case 'account-exists-with-different-credential':
        return 'This email is already linked to another sign-in method.';
    }
    return error.message ?? 'Something went wrong. Please try again.';
  }
  return 'Something went wrong. Please try again.';
}
