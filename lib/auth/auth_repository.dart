import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Global authentication state for the whole app (Module 14 pattern).
///
/// One instance is created in main.dart and provided with a
/// ChangeNotifierProvider, so every screen reads the same signed-in user.
/// Firebase keeps the session on the device, so the user stays signed in
/// after the app is closed and opened again (global login).
class AuthRepository extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;

  User? _user;
  User? get user => _user;

  /// True until the saved session (if any) has been loaded and checked.
  bool _initializing = true;
  bool get initializing => _initializing;

  /// True while a Firebase request is running (shows a spinner).
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _googleReady = false;

  AuthRepository() {
    // Listen to login / logout events and notify the UI.
    _auth.authStateChanges().listen(_onAuthStateChanged);
  }

  Future<void> _onAuthStateChanged(User? user) async {
    if (_initializing && user != null) {
      // First event after app start: the session restored from the device.
      // Force a token refresh so a session that was revoked elsewhere
      // (for example the password was reset from another device or by
      // e-mail) is rejected and the user must log in again.
      try {
        await user.getIdToken(true);
      } on FirebaseAuthException catch (e) {
        if (const {
          'user-token-expired',
          'user-disabled',
          'user-not-found',
          'invalid-user-token',
        }.contains(e.code)) {
          await signOut();
          return; // signOut triggers another event with user == null
        }
        // Other errors (e.g. offline): keep the cached session.
      }
    }
    _user = user;
    _initializing = false;
    notifyListeners();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  /// Wraps a Firebase call so the spinner always turns off.
  Future<T> _run<T>(Future<T> Function() action) async {
    _setLoading(true);
    try {
      return await action();
    } finally {
      _setLoading(false);
    }
  }

  // ---------------------------------------------------------------- email

  Future<void> signIn(String email, String password) => _run(() =>
      _auth.signInWithEmailAndPassword(email: email.trim(), password: password));

  Future<void> signUp(String email, String password) => _run(() =>
      _auth.createUserWithEmailAndPassword(
          email: email.trim(), password: password));

  Future<void> sendPasswordReset(String email) =>
      _run(() => _auth.sendPasswordResetEmail(email: email.trim()));

  /// Changes the password of the signed-in email user. Firebase asks for a
  /// recent login, so the user re-enters the current password first.
  Future<void> changePassword(String currentPassword, String newPassword) =>
      _run(() async {
        final current = _auth.currentUser;
        if (current == null || current.email == null) {
          throw FirebaseAuthException(
              code: 'no-current-user', message: 'No user is signed in.');
        }
        final credential = EmailAuthProvider.credential(
            email: current.email!, password: currentPassword);
        await current.reauthenticateWithCredential(credential);
        await current.updatePassword(newPassword);
      });

  // --------------------------------------------------------------- google

  Future<void> _ensureGoogleReady() async {
    if (_googleReady) return;
    // The web client ID is read from google-services.json
    // (default_web_client_id), so no IDs are hard-coded here.
    await _googleSignIn.initialize();
    _googleReady = true;
  }

  /// Signs in (or registers, on first use) with a Google account.
  /// Returns false if the user closed the Google account picker.
  Future<bool> signInWithGoogle() => _run(() async {
        await _ensureGoogleReady();
        final GoogleSignInAccount account;
        try {
          account = await _googleSignIn.authenticate();
        } on GoogleSignInException catch (e) {
          if (e.code == GoogleSignInExceptionCode.canceled) return false;
          rethrow;
        }
        final idToken = account.authentication.idToken;
        final credential = GoogleAuthProvider.credential(idToken: idToken);
        await _auth.signInWithCredential(credential);
        return true;
      });

  // ------------------------------------------------------------- sign out

  /// Signs out of Firebase and of the Google account picker, so the next
  /// Google sign-in asks which account to use.
  Future<void> signOut() async {
    try {
      await _ensureGoogleReady();
      await _googleSignIn.signOut();
    } catch (_) {/* Google not configured or not signed in */}
    await _auth.signOut();
  }

  /// Name of the provider the current user signed in with.
  String get providerName {
    final ids = _user?.providerData.map((p) => p.providerId).toList() ?? [];
    if (ids.contains('google.com')) return 'Google';
    if (ids.contains('password')) return 'Email / Password';
    return 'Unknown';
  }

  bool get isEmailUser =>
      _user?.providerData.any((p) => p.providerId == 'password') ?? false;
}

/// Turns Firebase / Google errors into short messages for a SnackBar.
String authErrorMessage(Object error) {
  if (error is FirebaseAuthException) {
    switch (error.code) {
      case 'invalid-email':
        return 'That email address is not valid.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'email-already-in-use':
        return 'An account already exists for that email.';
      case 'weak-password':
        return 'Password is too weak (use at least 6 characters).';
      case 'too-many-requests':
        return 'Too many attempts. Try again later.';
      case 'network-request-failed':
        return 'Network error. Check your connection.';
      case 'requires-recent-login':
        return 'Please log in again before changing the password.';
      case 'account-exists-with-different-credential':
        return 'This email is already registered with another sign-in method.';
      default:
        return error.message ?? error.code;
    }
  }
  if (error is GoogleSignInException) {
    return 'Google sign-in failed: ${error.description ?? error.code.name}';
  }
  return error.toString();
}
