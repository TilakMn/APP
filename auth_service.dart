import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/models.dart';

class AuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  User? get firebaseUser => _auth.currentUser;
  bool get isLoggedIn => _auth.currentUser != null;

  UserModel? _currentUser;
  UserModel? get currentUser => _currentUser;

  String? _verificationId;

  // ─── Phone OTP ────────────────────────────────────────────────
  Future<void> sendOTP({
    required String phoneNumber,
    required Function(String verificationId) onCodeSent,
    required Function(String error) onError,
  }) async {
    try {
      await _auth.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        verificationCompleted: (PhoneAuthCredential credential) async {
          await _auth.signInWithCredential(credential);
        },
        verificationFailed: (FirebaseAuthException e) {
          onError(e.message ?? 'Verification failed');
        },
        codeSent: (String verificationId, int? resendToken) {
          _verificationId = verificationId;
          onCodeSent(verificationId);
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          _verificationId = verificationId;
        },
        timeout: const Duration(seconds: 60),
      );
    } catch (e) {
      onError(e.toString());
    }
  }

  Future<String?> verifyOTP(String otp) async {
    try {
      if (_verificationId == null) return 'No verification ID found';
      final credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: otp,
      );
      final result = await _auth.signInWithCredential(credential);
      if (result.user != null) {
        await _ensureUserProfile(result.user!);
        return null;
      }
      return 'Sign-in failed';
    } on FirebaseAuthException catch (e) {
      return e.message ?? 'OTP verification failed';
    }
  }

  // ─── Email & Password ─────────────────────────────────────────
  Future<String?> signUpWithEmail(String email, String password, String username) async {
    try {
      final result = await _auth.createUserWithEmailAndPassword(
          email: email, password: password);
      if (result.user != null) {
        await _createUserProfile(result.user!, username: username, email: email);
        return null;
      }
      return 'Sign-up failed';
    } on FirebaseAuthException catch (e) {
      return e.message ?? 'Sign-up failed';
    }
  }

  Future<String?> signInWithEmail(String email, String password) async {
    try {
      final result = await _auth.signInWithEmailAndPassword(
          email: email, password: password);
      if (result.user != null) {
        await _loadUserProfile(result.user!.uid);
        return null;
      }
      return 'Sign-in failed';
    } on FirebaseAuthException catch (e) {
      return e.message ?? 'Sign-in failed';
    }
  }

  // ─── Profile helpers ──────────────────────────────────────────
  Future<void> _ensureUserProfile(User user) async {
    final doc = await _db.collection('users').doc(user.uid).get();
    if (!doc.exists) {
      await _createUserProfile(user,
          username: 'User_${user.uid.substring(0, 5)}',
          phone: user.phoneNumber ?? '');
    } else {
      _currentUser = UserModel.fromMap(doc.data()!);
      notifyListeners();
    }
  }

  Future<void> _createUserProfile(User user,
      {required String username, String? email, String? phone}) async {
    final model = UserModel(
      uid: user.uid,
      username: username,
      phone: phone ?? '',
      email: email,
      createdAt: DateTime.now(),
      isOnline: true,
    );
    await _db.collection('users').doc(user.uid).set(model.toMap());
    _currentUser = model;
    notifyListeners();
  }

  Future<void> _loadUserProfile(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    if (doc.exists) {
      _currentUser = UserModel.fromMap(doc.data()!);
      notifyListeners();
    }
  }

  Future<void> updateOnlineStatus(bool online) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    await _db.collection('users').doc(uid).update({
      'isOnline': online,
      'lastSeen': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<void> signOut() async {
    await updateOnlineStatus(false);
    await _auth.signOut();
    _currentUser = null;
    notifyListeners();
  }
}
