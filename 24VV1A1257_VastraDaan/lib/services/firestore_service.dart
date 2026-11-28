import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreService {
  static final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  // Test connection by creating a document
  static Future<void> testConnection() async {
    await _firestore.collection('test').doc('connection').set({
      'message': 'VastraDaan Firebase connection successful!',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}