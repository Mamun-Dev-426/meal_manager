
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class HouseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Generate 8 digit House PIN
  String _generatePin() {
    final random = Random.secure();
    return (10000000 + random.nextInt(90000000)).toString();
  }

  // Format Date
  String _dateKey(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  DateTime _onlyDate(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  // Get Current User House ID
  Future<String?> getCurrentHouseId() async {
    final user = _auth.currentUser;

    if (user == null) return null;

    final snapshot =
    await _firestore.collection('users').doc(user.uid).get();

    return snapshot.data()?['houseId']?.toString();
  }

  // Create House
  Future<Map<String, dynamic>> createHouse({
    required String houseName,
    required String ownerName,
    required String ownerNumber,
    required String ownerRoom,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User not logged in');
    }

    final pin = _generatePin();
    final houseRef = _firestore.collection('houses').doc();

    // Create House Document
    await houseRef.set({
      'houseName': houseName,
      'housePin': pin,
      'ownerId': user.uid,
      'createdAt': FieldValue.serverTimestamp(),
    });

    // Create House Invite
    await _firestore.collection('houseInvites').doc(pin).set({
      'houseId': houseRef.id,
      'houseName': houseName,
      'createdAt': FieldValue.serverTimestamp(),
      'createdBy': user.uid,
    });

    // Save Owner Information in Members
    await houseRef.collection('members').doc(user.uid).set({
      'uid': user.uid,
      'name': ownerName,
      'email': user.email ?? '',
      'number': ownerNumber,
      'room': ownerRoom,
      'role': 'owner',
      'joinedAt': FieldValue.serverTimestamp(),
    });

    // Save Owner Information in User Profile
    await _firestore.collection('users').doc(user.uid).set({
      'name': ownerName,
      'email': user.email ?? '',
      'number': ownerNumber,
      'room': ownerRoom,
      'houseId': houseRef.id,
      'houseName': houseName,
      'role': 'owner',
    }, SetOptions(merge: true));

    return {
      'houseId': houseRef.id,
      'houseName': houseName,
      'housePin': pin,
    };
  }

  // Join House
  Future<void> joinHouse({
    required String housePin,
    String? memberName,
    String? number,
    String? room,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User not logged in');
    }

    if (housePin.length != 8) {
      throw Exception('Invalid House PIN');
    }

    final inviteSnapshot =
    await _firestore.collection('houseInvites').doc(housePin).get();

    if (!inviteSnapshot.exists) {
      throw Exception('Invalid House PIN');
    }

    final inviteData = inviteSnapshot.data()!;

    final houseId = inviteData['houseId'].toString();
    final houseName = inviteData['houseName'].toString();

    await _firestore
        .collection('houses')
        .doc(houseId)
        .collection('members')
        .doc(user.uid)
        .set({
      'uid': user.uid,
      'name': memberName ?? user.displayName ?? 'Member',
      'email': user.email ?? '',
      'number': number ?? '',
      'room': room ?? '',
      'role': 'member',
      'inviteCode': housePin,
      'joinedAt': FieldValue.serverTimestamp(),
    });

    await _firestore.collection('users').doc(user.uid).set({
      'name': memberName ?? user.displayName ?? 'Member',
      'number': number ?? '',
      'room': room ?? '',
      'houseId': houseId,
      'houseName': houseName,
      'role': 'member',
    }, SetOptions(merge: true));
  }

  // Get House Members
  Stream<List<Map<String, String>>> getHouseMembers() async* {
    final user = _auth.currentUser;

    if (user == null) {
      yield [];
      return;
    }

    final userSnapshot =
    await _firestore.collection('users').doc(user.uid).get();

    final houseId = userSnapshot.data()?['houseId']?.toString();

    if (houseId == null || houseId.isEmpty) {
      yield [];
      return;
    }

    yield* _firestore
        .collection('houses')
        .doc(houseId)
        .collection('members')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();

        return {
          'uid': doc.id,
          'name': data['name']?.toString() ?? 'Unknown',
          'email': data['email']?.toString() ?? '',
          'number': data['number']?.toString() ??
              data['email']?.toString() ?? '',
          'room': data['room']?.toString() ?? '',
          'role': data['role']?.toString() ?? 'member',
        };
      }).toList();
    });
  }

  // Get Current User Role
  Future<String> getCurrentUserRole() async {
    final user = _auth.currentUser;

    if (user == null) return 'member';

    final snapshot =
    await _firestore.collection('users').doc(user.uid).get();

    return snapshot.data()?['role']?.toString() ?? 'member';
  }

  // Delete House Member (Owner Only)
  Future<void> deleteHouseMember({
    required String memberUid,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User not logged in');
    }

    final userSnapshot =
    await _firestore.collection('users').doc(user.uid).get();

    final userData = userSnapshot.data() ?? {};

    if (userData['role'] != 'owner') {
      throw Exception('Only owner can delete members');
    }

    final houseId = userData['houseId']?.toString();

    if (houseId == null || houseId.isEmpty) {
      throw Exception('House not found');
    }

    if (memberUid == user.uid) {
      throw Exception('Owner cannot delete themselves');
    }

    final memberRef = _firestore
        .collection('houses')
        .doc(houseId)
        .collection('members')
        .doc(memberUid);

    final memberSnapshot = await memberRef.get();

    if (!memberSnapshot.exists) {
      throw Exception('Member not found');
    }

    if (memberSnapshot.data()?['role'] == 'owner') {
      throw Exception('Owner cannot be deleted');
    }

    await memberRef.delete();

    await _firestore.collection('users').doc(memberUid).update({
      'houseId': FieldValue.delete(),
      'houseName': FieldValue.delete(),
      'role': FieldValue.delete(),
    });
  }

  // --------------------------------------------------
  // AUTOMATIC DAILY MEAL SYSTEM
  // --------------------------------------------------

  // Create daily meals for members if not already created.
  // Existing records are never overwritten.
  Future<void> _createDailyMealsForMembers({
    required String houseId,
    required DateTime date,
  }) async {
    final membersSnapshot = await _firestore
        .collection('houses')
        .doc(houseId)
        .collection('members')
        .get();

    final dateOnly = _onlyDate(date);

    for (final memberDoc in membersSnapshot.docs) {
      final memberData = memberDoc.data();

      final joinedAt = memberData['joinedAt'];

      if (joinedAt is Timestamp) {
        final joinedDate = _onlyDate(joinedAt.toDate());

        // Do not create meals before member joined.
        if (joinedDate.isAfter(dateOnly)) {
          continue;
        }
      }

      final memberUid = memberDoc.id;
      final memberName =
          memberData['name']?.toString() ?? 'Unknown Member';

      final mealRef = _firestore
          .collection('houses')
          .doc(houseId)
          .collection('meals')
          .doc(_dateKey(date))
          .collection('members')
          .doc(memberUid);

      // Transaction prevents duplicate daily meal creation.
      await _firestore.runTransaction((transaction) async {
        final mealSnapshot = await transaction.get(mealRef);

        if (mealSnapshot.exists) {
          return;
        }

        transaction.set(mealRef, {
          'uid': memberUid,
          'name': memberName,
          'Breakfast': 1,
          'Lunch': 1,
          'Dinner': 1,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });
    }
  }

  // Owner opens Meals Screen:
  // Generate missing daily meals up to today.
  Future<void> ensureDailyMeals() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User not logged in');
    }

    final userSnapshot =
    await _firestore.collection('users').doc(user.uid).get();

    final userData = userSnapshot.data() ?? {};

    if (userData['role'] != 'owner') {
      throw Exception('Only owner can generate daily meals');
    }

    final houseId = userData['houseId']?.toString();

    if (houseId == null || houseId.isEmpty) {
      throw Exception('House not found');
    }

    final houseRef = _firestore.collection('houses').doc(houseId);

    final houseSnapshot = await houseRef.get();

    if (!houseSnapshot.exists) {
      throw Exception('House not found');
    }

    final today = _onlyDate(DateTime.now());
    final houseData = houseSnapshot.data() ?? {};

    DateTime lastGeneratedDate;

    final savedDate = houseData['lastMealGeneratedDate'];

    if (savedDate is String && savedDate.isNotEmpty) {
      final parsedDate = DateTime.tryParse(savedDate);

      lastGeneratedDate = parsedDate == null
          ? today.subtract(const Duration(days: 1))
          : _onlyDate(parsedDate);
    } else {
      lastGeneratedDate = today.subtract(const Duration(days: 1));
    }

    // Generate every missed date one by one.
    var nextDate = lastGeneratedDate.add(const Duration(days: 1));

    while (!nextDate.isAfter(today)) {
      await _createDailyMealsForMembers(
        houseId: houseId,
        date: nextDate,
      );

      // Save progress after each completed day.
      await houseRef.update({
        'lastMealGeneratedDate': _dateKey(nextDate),
      });

      nextDate = nextDate.add(const Duration(days: 1));
    }

    // Also check today's missing records.
    await _createDailyMealsForMembers(
      houseId: houseId,
      date: today,
    );
  }

  // Get Daily Meal Records
  Stream<List<Map<String, dynamic>>> getDailyMealRecords(
      DateTime date,
      ) async* {
    final user = _auth.currentUser;

    if (user == null) {
      yield [];
      return;
    }

    final userSnapshot =
    await _firestore.collection('users').doc(user.uid).get();

    final houseId = userSnapshot.data()?['houseId']?.toString();

    if (houseId == null || houseId.isEmpty) {
      yield [];
      return;
    }

    yield* _firestore
        .collection('houses')
        .doc(houseId)
        .collection('meals')
        .doc(_dateKey(date))
        .collection('members')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();

        return {
          'uid': doc.id,
          'name': data['name']?.toString() ?? 'Unknown Member',
          'Breakfast': (data['Breakfast'] as num?)?.toInt() ?? 0,
          'Lunch': (data['Lunch'] as num?)?.toInt() ?? 0,
          'Dinner': (data['Dinner'] as num?)?.toInt() ?? 0,
        };
      }).toList();
    });
  }

  // Update Meal Count (Owner Only)
  Future<void> updateMealCount({
    required DateTime date,
    required String memberUid,
    required String memberName,
    required String mealType,
    required int change,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User not logged in');
    }

    final userSnapshot =
    await _firestore.collection('users').doc(user.uid).get();

    final userData = userSnapshot.data() ?? {};

    if (userData['role'] != 'owner') {
      throw Exception('Only owner can update meals');
    }

    final houseId = userData['houseId']?.toString();

    if (houseId == null || houseId.isEmpty) {
      throw Exception('House not found');
    }

    if (!['Breakfast', 'Lunch', 'Dinner'].contains(mealType)) {
      throw Exception('Invalid meal type');
    }

    if (change != 1 && change != -1) {
      throw Exception('Invalid meal change');
    }

    final memberRef = _firestore
        .collection('houses')
        .doc(houseId)
        .collection('members')
        .doc(memberUid);

    final memberSnapshot = await memberRef.get();

    if (!memberSnapshot.exists) {
      throw Exception('Member not found');
    }

    final mealRef = _firestore
        .collection('houses')
        .doc(houseId)
        .collection('meals')
        .doc(_dateKey(date))
        .collection('members')
        .doc(memberUid);

    await _firestore.runTransaction((transaction) async {
      final mealSnapshot = await transaction.get(mealRef);

      if (!mealSnapshot.exists) {
        throw Exception('Daily meal record not found');
      }

      final mealData = mealSnapshot.data() ?? {};

      final currentCount =
          (mealData[mealType] as num?)?.toInt() ?? 0;

      final newCount = currentCount + change;

      if (newCount < 0) {
        throw Exception('Meal count cannot be negative');
      }

      transaction.update(mealRef, {
        mealType: newCount,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  // --------------------------------------------------
  // BAZAR SYSTEM
  // --------------------------------------------------

  // Get current user's House and Role from Firestore
  Future<Map<String, dynamic>> _getBazarContext() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User not logged in');
    }

    final userSnapshot =
    await _firestore.collection('users').doc(user.uid).get();

    final houseId = userSnapshot.data()?['houseId']?.toString();

    if (houseId == null || houseId.isEmpty) {
      throw Exception('Please join a house first');
    }

    // Get role from House Members document
    final memberSnapshot = await _firestore
        .collection('houses')
        .doc(houseId)
        .collection('members')
        .doc(user.uid)
        .get();

    if (!memberSnapshot.exists) {
      throw Exception('You are not a member of this house');
    }

    final role =
        memberSnapshot.data()?['role']?.toString() ?? 'member';

    return {
      'uid': user.uid,
      'houseId': houseId,
      'role': role,
    };
  }

  // Get Bazar Records (Owner and Members can read)
  Stream<List<Map<String, dynamic>>> getBazarRecords() async* {
    final context = await _getBazarContext();

    final houseId = context['houseId'].toString();

    yield* _firestore
        .collection('houses')
        .doc(houseId)
        .collection('bazar')
        .orderBy('date', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();

        final dateValue = data['date'];

        DateTime bazarDate;

        if (dateValue is Timestamp) {
          bazarDate = dateValue.toDate();
        } else {
          bazarDate = DateTime.now();
        }

        return {
          'id': doc.id,
          'description': data['description']?.toString() ?? '',
          'amount': (data['amount'] as num?)?.toDouble() ?? 0.0,
          'date': bazarDate,
          'createdBy': data['createdBy']?.toString() ?? '',
        };
      }).toList();
    });
  }

  // Add Bazar (Owner Only)
  Future<void> addBazar({
    required String description,
    required double amount,
    required DateTime date,
  }) async {
    final context = await _getBazarContext();

    if (context['role'] != 'owner') {
      throw Exception('Only Owner can add Bazar');
    }

    final houseId = context['houseId'].toString();
    final uid = context['uid'].toString();

    await _firestore
        .collection('houses')
        .doc(houseId)
        .collection('bazar')
        .add({
      'description': description,
      'amount': amount,
      'date': Timestamp.fromDate(_onlyDate(date)),
      'createdBy': uid,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Update Bazar (Owner Only)
  Future<void> updateBazar({
    required String bazarId,
    required String description,
    required double amount,
    required DateTime date,
  }) async {
    final context = await _getBazarContext();

    if (context['role'] != 'owner') {
      throw Exception('Only Owner can update Bazar');
    }

    final houseId = context['houseId'].toString();

    await _firestore
        .collection('houses')
        .doc(houseId)
        .collection('bazar')
        .doc(bazarId)
        .update({
      'description': description,
      'amount': amount,
      'date': Timestamp.fromDate(_onlyDate(date)),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Delete Bazar (Owner Only)
  Future<void> deleteBazar({
    required String bazarId,
  }) async {
    final context = await _getBazarContext();

    if (context['role'] != 'owner') {
      throw Exception('Only Owner can delete Bazar');
    }

    final houseId = context['houseId'].toString();

    await _firestore
        .collection('houses')
        .doc(houseId)
        .collection('bazar')
        .doc(bazarId)
        .delete();
  }

  // --------------------------------------------------
  // DEPOSIT SYSTEM
  // --------------------------------------------------

  // Get Deposit Records (Owner and Members can read)
  Stream<List<Map<String, dynamic>>> getDepositRecords() async* {
    final context = await _getBazarContext();

    final houseId = context['houseId'].toString();

    yield* _firestore
        .collection('houses')
        .doc(houseId)
        .collection('deposits')
        .orderBy('date', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();

        final dateValue = data['date'];

        DateTime depositDate;

        if (dateValue is Timestamp) {
          depositDate = dateValue.toDate();
        } else {
          depositDate = DateTime.now();
        }

        return {
          'id': doc.id,
          'name': data['name']?.toString() ?? '',
          'amount': (data['amount'] as num?)?.toDouble() ?? 0.0,
          'date': depositDate,
          'createdBy': data['createdBy']?.toString() ?? '',
        };
      }).toList();
    });
  }

  // Add Deposit (Owner Only)
  Future<void> addDeposit({
    required String name,
    required double amount,
    required DateTime date,
  }) async {
    final context = await _getBazarContext();

    if (context['role'] != 'owner') {
      throw Exception('Only Owner can add Deposit');
    }

    final houseId = context['houseId'].toString();
    final uid = context['uid'].toString();

    await _firestore
        .collection('houses')
        .doc(houseId)
        .collection('deposits')
        .add({
      'name': name,
      'amount': amount,
      'date': Timestamp.fromDate(_onlyDate(date)),
      'createdBy': uid,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Delete Deposit (Owner Only)
  Future<void> deleteDeposit({
    required String depositId,
  }) async {
    final context = await _getBazarContext();

    if (context['role'] != 'owner') {
      throw Exception('Only Owner can delete Deposit');
    }

    final houseId = context['houseId'].toString();

    await _firestore
        .collection('houses')
        .doc(houseId)
        .collection('deposits')
        .doc(depositId)
        .delete();
  }
}
