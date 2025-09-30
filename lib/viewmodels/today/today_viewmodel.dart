import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class TodayViewModel extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  late final String todayDatePrefix; // yyyy-MM-dd
  DateTime? selectedDay;
  final Map<String, bool> optimisticDoneByDocId = {};

  void init() {
    final now = DateTime.now();
    todayDatePrefix = DateTime(
      now.year,
      now.month,
      now.day,
    ).toIso8601String().substring(0, 10);
    selectedDay = DateTime(now.year, now.month, now.day);
    notifyListeners();
  }

  Stream<QuerySnapshot> todosStream() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return const Stream.empty();
    return _firestore
        .collection('todos')
        .where('uid', isEqualTo: uid)
        .orderBy('date', descending: false)
        .snapshots();
  }

  Future<List<QuerySnapshot>> eventsFuture() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return [];

    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final singlePlans = _firestore
        .collection('plans')
        .where('uid', isEqualTo: uid)
        .where('start', isGreaterThanOrEqualTo: startOfDay.toIso8601String())
        .where('start', isLessThan: endOfDay.toIso8601String())
        .get();

    final repeatPlans = _firestore
        .collection('plans')
        .where('uid', isEqualTo: uid)
        .where('dates', arrayContains: startOfDay.toIso8601String())
        .get();

    return Future.wait([singlePlans, repeatPlans]);
  }

  Future<void> toggleTodoDone(String docId, bool newValue) async {
    await _firestore.collection('todos').doc(docId).update({
      'isDone': newValue,
    });
  }
}
