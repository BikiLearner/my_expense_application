import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:expence_app/core/constants/collection_name_constant.dart';
import 'package:expence_app/core/services/session_maganger.dart';
import 'package:flutter/foundation.dart';

import '../models/income_model.dart';

class IncomeDatasource {
  IncomeDatasource({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  DocumentReference userReference = SessionManager.instance.userRef;

  // ===========================================================================
  // REFERENCE GENERATORS
  // ===========================================================================

  CollectionReference<Map<String, dynamic>> _incomeCollectionRef() {
    return userReference.collection(CollectionName.income);
  }

  DocumentReference<Map<String, dynamic>> _incomeRef({String? incomeId}) {
    return _incomeCollectionRef().doc(incomeId);
  }

  // ===========================================================================
  // FETCH INCOMES
  // ===========================================================================

  Future<List<IncomeModel>> fetchIncomes() async {
    try {
      final snapshot = await _incomeCollectionRef()
          .orderBy('earnedDate', descending: true)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();

        return IncomeModel(
          id: doc.id,
          dateAdded: (data['dateAdded'] as Timestamp).toDate(),
          source: data['source'] ?? '',
          description: data['description'] ?? '',
          amount: (data['amount'] as num).toDouble(),
          earnedDate: data['earnedDate'] != null
              ? (data['earnedDate'] as Timestamp).toDate()
              : (data['dateAdded'] as Timestamp).toDate(),
        );
      }).toList();
    } catch (e, stackTrace) {
      debugPrint('❌ Failed to fetch incomes: $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  // ===========================================================================
  // ADD INCOME
  // ===========================================================================

  Future<void> addIncome({
    required String source,
    required String description,
    required double amount,
    required DateTime earnedDate,
  }) async {
    try {
      final incomeRef = _incomeRef();

      await incomeRef.set({
        'source': source,
        'description': description,
        'amount': amount,
        'earnedDate': Timestamp.fromDate(earnedDate),
        'dateAdded': Timestamp.now(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (kDebugMode) {
        debugPrint('✅ Income added: ₹$amount');
      }
    } catch (e, stackTrace) {
      debugPrint('❌ Failed to add income: $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  // ===========================================================================
  // UPDATE INCOME
  // ===========================================================================

  Future<void> updateIncome({
    required String incomeId,
    required String source,
    required String description,
    required double amount,
    required DateTime earnedDate,
  }) async {
    try {
      await _incomeRef(incomeId: incomeId).update({
        'source': source,
        'description': description,
        'amount': amount,
        'earnedDate': Timestamp.fromDate(earnedDate),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (kDebugMode) {
        debugPrint('✅ Income updated: $incomeId');
      }
    } catch (e, stackTrace) {
      debugPrint('❌ Failed to update income: $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  // ===========================================================================
  // DELETE INCOME
  // ===========================================================================

  Future<void> deleteIncome({required String incomeId}) async {
    try {
      await _incomeRef(incomeId: incomeId).delete();

      if (kDebugMode) {
        debugPrint('✅ Income deleted: $incomeId');
      }
    } catch (e, stackTrace) {
      debugPrint('❌ Failed to delete income: $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }
}
