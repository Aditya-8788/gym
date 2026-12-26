import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

abstract class AuthRemoteDataSource {
  Future<User> login(String email, String password);
  Future<User> signup(String name, String email, String password);
  Future<User> signInWithGoogle();
  Future<void> logout();
  Future<void> sendPasswordReset(String email);
  Stream<User?> authStateChanges();
  User? get currentUser;
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final FirebaseAuth firebaseAuth;
  final GoogleSignIn googleSignIn;

  AuthRemoteDataSourceImpl({
    FirebaseAuth? firebaseAuth,
    GoogleSignIn? googleSignIn,
  })  : firebaseAuth = firebaseAuth ?? FirebaseAuth.instance,
        googleSignIn = googleSignIn ?? GoogleSignIn.instance;

  /// Web (client_type 3) OAuth client from google-services.json.
  /// Required by google_sign_in 7.x on Android to obtain an idToken
  /// that Firebase Auth accepts.
  static const String _serverClientId =
      '307849261215-bj2q459qmlf4m9cmn23s6lhnrj1buk9m.apps.googleusercontent.com';

  static Future<void>? _googleInit;

  Future<void> _ensureGoogleInitialized() {
    return _googleInit ??= googleSignIn
        .initialize(serverClientId: _serverClientId)
        .catchError((Object e) {
      _googleInit = null; // allow retry on next tap
      throw e;
    });
  }

  @override
  User? get currentUser {
    return firebaseAuth.currentUser;
  }

  @override
  Future<User> login(String email, String password) async {
    final result = await firebaseAuth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );

    return result.user!;
  }

  @override
  Future<User> signup(String name, String email, String password) async {
    final result = await firebaseAuth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    await result.user!.updateDisplayName(name);
    await result.user!.reload();

    return firebaseAuth.currentUser!;
  }

  @override
  Future<User> signInWithGoogle() async {
    await _ensureGoogleInitialized();

    final googleUser = await googleSignIn.authenticate(
      scopeHint: const ['email', 'profile'],
    );

    final idToken = googleUser.authentication.idToken;
    if (idToken == null) {
      throw Exception(
        'Google did not return an ID token. Check the OAuth client setup.',
      );
    }

    final credential = GoogleAuthProvider.credential(idToken: idToken);

    final userCredential = await firebaseAuth.signInWithCredential(
      credential,
    );

    return userCredential.user!;
  }

  @override
  Future<void> logout() async {
    try {
      await googleSignIn.signOut();
    } catch (_) {
      // Not signed in with Google - nothing to do.
    }
    await firebaseAuth.signOut();
  }

  @override
  Future<void> sendPasswordReset(String email) {
    return firebaseAuth.sendPasswordResetEmail(email: email);
  }

  @override
  Stream<User?> authStateChanges() => firebaseAuth.authStateChanges();
}