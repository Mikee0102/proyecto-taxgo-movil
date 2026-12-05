// lib/services/auth_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/user_model.dart';
import 'biometric_service.dart';

class AuthService {
  // 1. Instancia estática privada de la clase
  static final AuthService _instance = AuthService._internal();

  // 2. Constructor factory que siempre retorna la misma instancia
  factory AuthService() {
    return _instance;
  }

  // 3. Constructor privado real (evita que se instancie con 'new AuthService()')
  AuthService._internal();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // En v7 es un singleton
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  bool _isGoogleSignInInitialized = false;

  Stream<User?> get verifiedAuthStateChanges =>
      _auth.idTokenChanges().asyncMap((user) async {
        if (user == null) return null;

        try {
          final token = await user.getIdToken();
          if (token == null || token.isEmpty) {
            await _auth.signOut();
            return null;
          }
          return user;
        } on FirebaseAuthException catch (error) {
          const invalidSessionCodes = {
            'invalid-user-token',
            'user-disabled',
            'user-not-found',
            'user-token-expired',
          };
          // Sin internet: se conserva la sesión guardada para que la app
          // funcione offline con la caché de Firestore.
          if (error.code == 'network-request-failed') return user;
          if (!invalidSessionCodes.contains(error.code)) rethrow;

          await _auth.signOut();
          return null;
        }
      });

  // Usuario actual
  User? get currentUser => _auth.currentUser;

  // Asegura la inicialización de GoogleSignIn v7
  Future<void> _ensureGoogleInitialized() async {
    if (!_isGoogleSignInInitialized) {
      await _googleSignIn.initialize(
        serverClientId:
            '889076176339-uea5q8576v30nj7k0qm1275je71m1lj7.apps.googleusercontent.com',
      );
      _isGoogleSignInInitialized = true;
    }
  }

  // Stream para obtener el perfil de Firestore en tiempo real
  Stream<UserModel?> streamUserProfile(String uid) {
    return _db.collection('users').doc(uid).snapshots().map((doc) {
      if (!doc.exists) return null;
      return UserModel.fromFirestore(doc);
    });
  }

  // 1. Iniciar sesión con Correo y Contraseña
  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    return await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  // 1b. Recuperar contraseña: Firebase envía un correo con el enlace.
  Future<void> sendPasswordResetEmail(String email) async {
    await _auth.setLanguageCode('es');
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  // 2. Registro con Correo y Contraseña
  Future<UserCredential> registerWithEmail({
    required String email,
    required String password,
    required String name,
    bool termsAccepted = false,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    await cred.user?.updateDisplayName(name);

    await _createUserDoc(
      uid: cred.user!.uid,
      name: name,
      email: email.trim(),
      avatarUrl: null,
      termsAccepted: termsAccepted,
    );

    return cred;
  }

  // 3. Inicio de sesión con Google (Adaptado a google_sign_in 7.x)
  Future<UserCredential?> signInWithGoogle() async {
    try {
      await _ensureGoogleInitialized();

      // En v7 se utiliza authenticate() en lugar de signIn()
      final GoogleSignInAccount googleUser = await _googleSignIn.authenticate();

      // authentication en v7 es sincrónico (sin await) y provee el idToken
      final GoogleSignInAuthentication googleAuth = googleUser.authentication;

      // Para obtener el accessToken se solicitan los scopes mediante authorizationClient
      final clientAuth = await googleUser.authorizationClient.authorizeScopes([
        'email',
        'profile',
      ]);

      final OAuthCredential credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
        accessToken: clientAuth.accessToken,
      );

      final userCredential = await _auth.signInWithCredential(credential);
      final user = userCredential.user;

      if (user != null) {
        await _createUserDoc(
          uid: user.uid,
          name: user.displayName ?? 'Usuario',
          email: user.email ?? '',
          avatarUrl: user.photoURL,
        );
      }

      return userCredential;
    } on GoogleSignInException catch (_) {
      // Si el usuario cancela la hoja de inicio de sesión o falla la interacción
      return null;
    } catch (e) {
      rethrow;
    }
  }

  // 4. Crear documento del usuario si no existe
  Future<void> _createUserDoc({
    required String uid,
    required String name,
    required String email,
    String? avatarUrl,
    bool termsAccepted = false,
  }) async {
    final userRef = _db.collection('users').doc(uid);
    final doc = await userRef.get();

    if (!doc.exists) {
      await userRef.set({
        'name': name,
        'email': email,
        'avatarUrl': avatarUrl,
        // 'role' no se escribe: las reglas compartidas con la PWA lo bloquean
        // y UserModel asume 'user' cuando no existe.
        if (termsAccepted) 'termsAcceptedAt': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } else {
      final data = <String, Object?>{'updatedAt': FieldValue.serverTimestamp()};
      if (avatarUrl != null) {
        data['avatarUrl'] = avatarUrl;
      }
      await userRef.update(data);
    }
  }

  Future<bool> hasAcceptedTerms(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    if (!doc.exists) return false;
    return doc.data()?.containsKey('termsAcceptedAt') ?? false;
  }

  Future<void> acceptTerms(String uid) async {
    await _db.collection('users').doc(uid).set({
      'termsAcceptedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // 5. Cerrar sesión
  Future<void> signOut() async {
    BiometricService.clearSession();
    await _googleSignIn.signOut();
    await _auth.signOut();
  }
}
