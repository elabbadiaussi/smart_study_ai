import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  static User? get currentUser => _auth.currentUser;
  static Stream<User?> get authStateChanges => _auth.authStateChanges();

  // ============ REGISTER / LOGIN ============
  static Future<String?> register({
    required String email,
    required String password,
    String? displayName,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      if (displayName != null && displayName.isNotEmpty) {
        await credential.user?.updateDisplayName(displayName);
      }
      return null;
    } on FirebaseAuthException catch (e) {
      return _mapError(e.code);
    } catch (e) {
      return 'Erreur inconnue : $e';
    }
  }

  static Future<String?> login({
    required String email,
    required String password,
  }) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return null;
    } on FirebaseAuthException catch (e) {
      return _mapError(e.code);
    } catch (e) {
      return 'Erreur inconnue : $e';
    }
  }

static Future<void> logout() async {
    await GoogleSignIn.instance.signOut();
    await _auth.signOut();
  }
  // ============ PROFIL ============
  static Future<String?> updateDisplayName(String name) async {
    try {
      await _auth.currentUser?.updateDisplayName(name.trim());
      await _auth.currentUser?.reload();
      return null;
    } catch (e) {
      return 'Erreur : $e';
    }
  }



  // ============ GOOGLE SIGN-IN ============
  static Future<String?> signInWithGoogle() async {
    try {
      final googleSignIn = GoogleSignIn.instance;

      // 1. Identité : ouvre le sélecteur de compte Google
      final GoogleSignInAccount googleUser =
          await googleSignIn.authenticate();

      // 2. Autorisation : récupère le token d'accès
      final authorization = await googleUser.authorizationClient
          .authorizeScopes(['email', 'profile']);

      // 3. Crée la credential Firebase
      final credential = GoogleAuthProvider.credential(
        idToken: googleUser.authentication.idToken,
        accessToken: authorization.accessToken,
      );

      // 4. Connexion à Firebase
      await _auth.signInWithCredential(credential);
      return null;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return null; // l'utilisateur a annulé, pas une vraie erreur
      }
      return 'Erreur Google : ${e.code.name}';
    } on FirebaseAuthException catch (e) {
      return _mapError(e.code);
    } catch (e) {
      return 'Erreur inconnue : $e';
    }
  }


  static Future<String?> updatePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null || user.email == null) return 'Non connecté';

      // Re-vérifier le mot de passe actuel
      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );
      await user.reauthenticateWithCredential(credential);

      // Changer le mdp
      await user.updatePassword(newPassword);
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        return 'Mot de passe actuel incorrect.';
      }
      return _mapError(e.code);
    } catch (e) {
      return 'Erreur : $e';
    }
  }

  static Future<String?> deleteAccount(String currentPassword) async {
    try {
      final user = _auth.currentUser;
      if (user == null || user.email == null) return 'Non connecté';

      // Re-authentifier
      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );
      await user.reauthenticateWithCredential(credential);

      // Supprimer les données utilisateur
      await FirebaseDatabase.instance.ref('users/${user.uid}').remove();

      // Supprimer le compte
      await user.delete();
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        return 'Mot de passe incorrect.';
      }
      return _mapError(e.code);
    } catch (e) {
      return 'Erreur : $e';
    }
  }

  // ============ ERREURS ============
  static String _mapError(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'Cet email est déjà utilisé.';
      case 'invalid-email':
        return 'Email invalide.';
      case 'weak-password':
        return 'Mot de passe trop faible (min 6 caractères).';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email ou mot de passe incorrect.';
      case 'requires-recent-login':
        return 'Reconnecte-toi puis réessaie.';
      case 'network-request-failed':
        return 'Pas de connexion internet.';
      default:
        return 'Erreur : $code';
    }
  }
}