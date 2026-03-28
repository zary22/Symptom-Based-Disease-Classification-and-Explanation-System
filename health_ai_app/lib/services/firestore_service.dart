import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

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
