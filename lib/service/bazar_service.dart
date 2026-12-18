
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class BazarService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Get current user's House ID
  Future<String> getHouseId() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please login first.');
    }

    final userDoc =
    await _firestore.collection('users').doc(user.uid).get();

    final houseId = userDoc.data()?['houseId'];

    if (houseId == null || houseId.toString().isEmpty) {
      throw Exception('You are not connected to any House.');
    }

    return houseId.toString();
  }

  // Add Bazar - Owner Only
  Future<void> addBazar({
    required String description,
    required double amount,
    required DateTime date,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please login first.');
    }

    final houseId = await getHouseId();

    final memberDoc = await _firestore
        .collection('houses')
        .doc(houseId)
        .collection('members')
        .doc(user.uid)
        .get();

    if (memberDoc.data()?['role'] != 'owner') {
      throw Exception('Only House Owner can add Bazar.');
    }

    await _firestore
        .collection('houses')
        .doc(houseId)
        .collection('bazar')
        .add({
      'description': description.trim(),
      'amount': amount,
      'date': Timestamp.fromDate(date),
      'addedBy': user.uid,
      'addedByName': memberDoc.data()?['name'] ?? 'Owner',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // Get House Bazar Records
  Stream<QuerySnapshot<Map<String, dynamic>>> getBazarList() async* {
    final houseId = await getHouseId();

    yield* _firestore
        .collection('houses')
        .doc(houseId)
        .collection('bazar')
        .orderBy('date', descending: true)
        .snapshots();
  }
}
