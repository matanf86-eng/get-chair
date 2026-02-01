import 'package:firebase_auth/firebase_auth.dart' as auth;
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user.dart' as app_user;

class AuthService {
  final auth.FirebaseAuth _auth = auth.FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Get current user
  auth.User? get currentUser => _auth.currentUser;

  // Auth state changes
  Stream<auth.User?> get authStateChanges => _auth.authStateChanges();

  // Sign in with email and password
  Future<auth.User?> signInWithEmail(String email, String password) async {
    try {
      auth.UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return result.user;
    } catch (e) {
      print('Sign in error: $e');
      rethrow;
    }
  }

  // Register with email and password
  Future<auth.User?> registerWithEmail(
    String email,
    String password,
    String name,
    String phone,
  ) async {
    try {
      auth.UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      auth.User? user = result.user;
      if (user != null) {
        // Create user document in Firestore
        await _createUserDocument(user.uid, name, email, phone);
      }

      return user;
    } catch (e) {
      print('Registration error: $e');
      rethrow;
    }
  }

  // Create user document
  Future<void> _createUserDocument(
    String userId,
    String name,
    String email,
    String phone,
  ) async {
    app_user.User newUser = app_user.User(
      id: userId,
      name: name,
      email: email,
      phone: phone,
      isHolder: false,
      isVerified: false,
      rating: 5.0,
      totalBookings: 0,
      createdAt: DateTime.now(),
    );

    await _firestore.collection('users').doc(userId).set(newUser.toMap());
  }

  // Sign out
  Future<void> signOut() async {
    await _auth.signOut();
  }

  // Reset password
  Future<void> resetPassword(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
  }

  // Check if user exists in Firestore
  Future<bool> userExists(String userId) async {
    DocumentSnapshot doc =
        await _firestore.collection('users').doc(userId).get();
    return doc.exists;
  }
}
