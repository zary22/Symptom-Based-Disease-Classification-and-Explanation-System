import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class LocalStorageService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ── Auth ──────────────────────────────────────────────────────────────────

  /// Register a new user with Firebase Auth. Returns `true` on success.
  /// Throws a descriptive string on failure.
  static Future<bool> register({
    required String email,
    required String password,
    required String name,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    final uid = cred.user!.uid;

    // Create user profile in Firestore
    await _db.collection('users').doc(uid).set({
      'name': name,
      'email': email,
      'age': '',
      'gender': '',
      'profileComplete': false,
      'createdAt': FieldValue.serverTimestamp(),
    });

    return true;
  }

  /// Login with Firebase Auth. Returns `true` on success.
  /// Throws a descriptive string on failure.
  static Future<bool> login({
    required String email,
    required String password,
  }) async {
    await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    return true;
  }

  static Future<void> logout() async {
    await _auth.signOut();
  }

  static Future<bool> isLoggedIn() async {
    return _auth.currentUser != null;
  }

  // ── User Profile ──────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>?> getCurrentUser() async {
    final user = _auth.currentUser;
    if (user == null) return null;

    final doc = await _db.collection('users').doc(user.uid).get();
    if (!doc.exists) return null;

    final data = Map<String, dynamic>.from(doc.data()!);
    data['email'] = user.email;
    data['uid'] = user.uid;
    return data;
  }

  static Future<void> updateProfile({
    required String name,
    required String age,
    required String gender,
  }) async {
    final user = _auth.currentUser;
    if (user == null) return;

    await _db.collection('users').doc(user.uid).update({
      'name': name,
      'age': age,
      'gender': gender,
      'profileComplete': true,
    });
  }

  static Future<bool> isProfileComplete() async {
    final userData = await getCurrentUser();
    return userData?['profileComplete'] == true;
  }

  // ── Prediction History ────────────────────────────────────────────────────

  static Future<void> savePrediction(Map<String, dynamic> result) async {
    final user = _auth.currentUser;
    if (user == null) return;

    result['timestamp'] = FieldValue.serverTimestamp();

    await _db
        .collection('users')
        .doc(user.uid)
        .collection('predictions')
        .add(result);
  }

  static Future<List<Map<String, dynamic>>> getPredictions() async {
    final user = _auth.currentUser;
    if (user == null) return [];

    final snap = await _db
        .collection('users')
        .doc(user.uid)
        .collection('predictions')
        .orderBy('timestamp', descending: true)
        .limit(50)
        .get();

    return snap.docs.map((doc) {
      final data = Map<String, dynamic>.from(doc.data());
      // Convert Firestore Timestamp to ISO string for UI compatibility
      if (data['timestamp'] is Timestamp) {
        data['timestamp'] =
            (data['timestamp'] as Timestamp).toDate().toIso8601String();
      }
      data['docId'] = doc.id;
      return data;
    }).toList();
  }

  static Future<void> clearHistory() async {
    final user = _auth.currentUser;
    if (user == null) return;

    final snap = await _db
        .collection('users')
        .doc(user.uid)
        .collection('predictions')
        .get();

    final batch = _db.batch();
    for (final doc in snap.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }
}
