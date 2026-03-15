import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../features/subscription/domain/subscription_model.dart';
import '../features/auth/domain/user_model.dart';

class SubscriptionService extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  CollectionReference get _subscriptionsCollection =>
      _firestore.collection('subscriptions');
  
  CollectionReference get _usersCollection =>
      _firestore.collection('users');

  Future<SubscriptionModel?> getCurrentSubscription(String adminId) async {
    try {
      final snapshot = await _subscriptionsCollection
          .where('adminId', isEqualTo: adminId)
          .where('isActive', isEqualTo: true)
          .orderBy('createdAt', descending: true)
          .limit(1)
          .get();
      
      if (snapshot.docs.isEmpty) {
        return SubscriptionModel.createFree(adminId);
      }
      
      return SubscriptionModel.fromFirestore(snapshot.docs.first);
    } catch (e) {
      debugPrint('Error getting subscription: $e');
      return SubscriptionModel.createFree(adminId);
    }
  }

  Stream<SubscriptionModel?> subscriptionStream(String adminId) {
    return _subscriptionsCollection
        .where('adminId', isEqualTo: adminId)
        .where('isActive', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .limit(1)
        .snapshots()
        .map((snapshot) {
      if (snapshot.docs.isEmpty) {
        return SubscriptionModel.createFree(adminId);
      }
      return SubscriptionModel.fromFirestore(snapshot.docs.first);
    });
  }

  Future<List<SubscriptionModel>> getSubscriptionHistory(String adminId) async {
    final snapshot = await _subscriptionsCollection
        .where('adminId', isEqualTo: adminId)
        .orderBy('createdAt', descending: true)
        .get();
    
    return snapshot.docs
        .map((doc) => SubscriptionModel.fromFirestore(doc))
        .toList();
  }

  Future<bool> upgradePlan({
    required String adminId,
    required SubscriptionPlan newPlan,
    required bool isYearly,
    required double amountPaid,
    String? transactionId,
  }) async {
    try {
      final batch = _firestore.batch();
      
      final existingSnapshot = await _subscriptionsCollection
          .where('adminId', isEqualTo: adminId)
          .where('isActive', isEqualTo: true)
          .get();
      
      for (var doc in existingSnapshot.docs) {
        batch.update(doc.reference, {'isActive': false});
      }
      
      final endDate = isYearly
          ? DateTime.now().add(const Duration(days: 365))
          : DateTime.now().add(const Duration(days: 30));
      
      final newSubscription = SubscriptionModel(
        id: '',
        adminId: adminId,
        plan: newPlan,
        startDate: DateTime.now(),
        endDate: endDate,
        isActive: true,
        isYearly: isYearly,
        amountPaid: amountPaid,
        transactionId: transactionId,
        createdAt: DateTime.now(),
      );
      
      final newDocRef = _subscriptionsCollection.doc();
      batch.set(newDocRef, newSubscription.toFirestore());
      
      batch.update(_usersCollection.doc(adminId), {
        'subscriptionPlan': newPlan.name,
        'subscriptionEndDate': Timestamp.fromDate(endDate),
      });
      
      await batch.commit();
      
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error upgrading plan: $e');
      return false;
    }
  }

  Future<bool> cancelSubscription(String adminId) async {
    try {
      final batch = _firestore.batch();
      
      final existingSnapshot = await _subscriptionsCollection
          .where('adminId', isEqualTo: adminId)
          .where('isActive', isEqualTo: true)
          .get();
      
      for (var doc in existingSnapshot.docs) {
        batch.update(doc.reference, {'isActive': false});
      }
      
      batch.update(_usersCollection.doc(adminId), {
        'subscriptionPlan': 'free',
        'subscriptionEndDate': null,
      });
      
      await batch.commit();
      
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error cancelling subscription: $e');
      return false;
    }
  }

  Future<bool> canAddWorker(UserModel admin, int currentWorkerCount) async {
    final features = admin.subscriptionFeatures;
    if (features.maxWorkers == -1) return true;
    return currentWorkerCount < features.maxWorkers;
  }

  Future<bool> canCreateTask(UserModel admin, int currentTaskCount) async {
    final features = admin.subscriptionFeatures;
    if (features.maxTasks == -1) return true;
    return currentTaskCount < features.maxTasks;
  }

  bool hasFeature(UserModel admin, String featureName) {
    final features = admin.subscriptionFeatures;
    switch (featureName) {
      case 'advancedReports':
        return features.advancedReports;
      case 'prioritySupport':
        return features.prioritySupport;
      case 'customBranding':
        return features.customBranding;
      case 'apiAccess':
        return features.apiAccess;
      case 'bulkTaskAssignment':
        return features.bulkTaskAssignment;
      case 'exportData':
        return features.exportData;
      case 'chatFeature':
        return features.chatFeature;
      case 'fileAttachments':
        return features.fileAttachments;
      default:
        return false;
    }
  }
}
