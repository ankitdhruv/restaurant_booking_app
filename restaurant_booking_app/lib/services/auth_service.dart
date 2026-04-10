import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart'; // ✅ ADD THIS
import '../models/user_model.dart';
import '../utils/app_constants.dart';

class AuthService {
  final fb_auth.FirebaseAuth _auth = fb_auth.FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  fb_auth.User? get currentUser => _auth.currentUser;

  Stream<fb_auth.User?> get authStateChanges => _auth.authStateChanges();

  Future<UserModel?> signUp({
    required String email,
    required String password,
    required String name,
    required String role,
    String? phone,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    final user = UserModel(
      uid: credential.user!.uid,
      email: email,
      name: name,
      role: role,
      phone: phone,
      createdAt: DateTime.now(),
    );

    await _firestore
        .collection(AppConstants.usersCollection)
        .doc(user.uid)
        .set(user.toMap());

    await credential.user!.updateDisplayName(name);

    return user;
  }

  Future<UserModel?> signIn({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );

    final user = await getUserData(credential.user!.uid);

    // 🔥 CRITICAL FIX — SAVE PLAYER ID AFTER LOGIN
    await savePlayerIdAfterLogin(credential.user!.uid);

    return user;
  }

  Future<UserModel?> getUserData(String uid) async {
    final doc = await _firestore
        .collection(AppConstants.usersCollection)
        .doc(uid)
        .get();

    if (doc.exists) {
      return UserModel.fromMap(doc.data()!);
    }
    return null;
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  Future<void> resetPassword(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
  }

  Future<void> updateProfile(String uid, Map<String, dynamic> data) async {
    await _firestore
        .collection(AppConstants.usersCollection)
        .doc(uid)
        .update(data);
  }

  // 🔥 SAVE PLAYER ID AFTER LOGIN (FINAL WORKING VERSION)
  Future<void> savePlayerIdAfterLogin(String uid) async {
    try {
      // ⏳ wait for OneSignal to be ready
      await Future.delayed(const Duration(seconds: 2));

      final playerId = OneSignal.User.pushSubscription.id;

      print("🆔 Player ID after login: $playerId");

      if (playerId != null && playerId.isNotEmpty) {
        await _firestore
            .collection(AppConstants.usersCollection)
            .doc(uid)
            .set({
          'playerId': playerId,
        }, SetOptions(merge: true));

        print("✅ Player ID saved to Firestore");
      } else {
        print("❌ Player ID is NULL even after delay");
      }
    } catch (e) {
      print("❌ Error saving player ID: $e");
    }
  }
}