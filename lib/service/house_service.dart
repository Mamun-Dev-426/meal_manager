
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class HouseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Generate 8 digit House Code
  String _generatePin() {
    final random = Random.secure();
    return (10000000 + random.nextInt(90000000)).toString();
  }

  // Create House
  Future<Map<String, String>> createHouse({
    required String houseName,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please login first.');
    }

    final userRef = _firestore.collection('users').doc(user.uid);
    final houseRef = _firestore.collection('houses').doc();

    final pin = _generatePin();

    // House Invite Reference
    final inviteRef = _firestore.collection('houseInvites').doc(pin);

    final userSnapshot = await userRef.get();
    final userData = userSnapshot.data() ?? {};

    if (userData['houseId'] != null &&
        userData['houseId'].toString().isNotEmpty) {
      throw Exception('You are already a member of a House.');
    }

    final userName =
        userData['name'] ?? user.displayName ?? 'User';

    final batch = _firestore.batch();

    // Create House
    batch.set(houseRef, {
      'houseId': houseRef.id,
      'houseName': houseName.trim(),
      'ownerId': user.uid,
      'createdAt': FieldValue.serverTimestamp(),
    });

    // Create House Invite Code
    batch.set(inviteRef, {
      'houseId': houseRef.id,
      'houseName': houseName.trim(),
      'createdBy': user.uid,
      'createdAt': FieldValue.serverTimestamp(),
    });

    // Add Creator as First Member
    final memberRef =
    houseRef.collection('members').doc(user.uid);

    batch.set(memberRef, {
      'uid': user.uid,
      'name': userName,
      'email': user.email ?? '',
      'role': 'owner',
      'joinedAt': FieldValue.serverTimestamp(),
    });

    // Save House ID in User Profile
    batch.set(
      userRef,
      {
        'houseId': houseRef.id,
        'houseName': houseName.trim(),
        'role': 'owner',
      },
      SetOptions(merge: true),
    );

    await batch.commit();

    return {
      'houseId': houseRef.id,
      'houseName': houseName.trim(),
      'housePin': pin,
    };
  }

  // Join House Using 8 Digit Code
  Future<Map<String, String>> joinHouse({
    required String housePin,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please login first.');
    }

    final pin = housePin.trim();

    if (!RegExp(r'^\d{8}$').hasMatch(pin)) {
      throw Exception('Please enter a valid 8 digit House Code.');
    }

    final userRef = _firestore.collection('users').doc(user.uid);

    // Check User Profile
    final userSnapshot = await userRef.get();
    final userData = userSnapshot.data() ?? {};

    if (userData['houseId'] != null &&
        userData['houseId'].toString().isNotEmpty) {
      throw Exception('You are already a member of a House.');
    }

    // Find House Using Invite Code
    final inviteRef = _firestore.collection('houseInvites').doc(pin);
    final inviteSnapshot = await inviteRef.get();

    if (!inviteSnapshot.exists) {
      throw Exception('Invalid House Code. House not found.');
    }

    final inviteData = inviteSnapshot.data()!;

    final houseId = inviteData['houseId'] as String;
    final houseName = inviteData['houseName'] as String;

    final houseRef = _firestore.collection('houses').doc(houseId);

    final userName =
        userData['name'] ?? user.displayName ?? 'User';

    final batch = _firestore.batch();

    // Add User to House Members
    final memberRef =
    houseRef.collection('members').doc(user.uid);

    batch.set(memberRef, {
      'uid': user.uid,
      'name': userName,
      'email': user.email ?? '',
      'role': 'member',
      'inviteCode': pin,
      'joinedAt': FieldValue.serverTimestamp(),
    });

    // Update User Profile
    batch.set(
      userRef,
      {
        'houseId': houseId,
        'houseName': houseName,
        'role': 'member',
      },
      SetOptions(merge: true),
    );

    await batch.commit();

    return {
      'houseId': houseId,
      'houseName': houseName,
    };
  }
}
