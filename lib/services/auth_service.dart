import 'dart:async';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../features/auth/domain/user_model.dart';
import '../core/constants/app_constants.dart';

class AuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? _firebaseUser;
  UserModel? _currentUserModel;
  bool _isLoading = true;
  String? _error;
  String? _verificationId;
  int? _resendToken;
  bool _isVerifyingPhone = false;

  // Real-time listener for user document changes
  StreamSubscription<DocumentSnapshot>? _userDocSubscription;

  User? get firebaseUser => _firebaseUser;
  UserModel? get currentUserModel => _currentUserModel;
  bool get isLoading => _isLoading;
  bool get isLoggedIn => _firebaseUser != null && _currentUserModel != null;
  String? get error => _error;
  String? get verificationId => _verificationId;
  bool get isVerifyingPhone => _isVerifyingPhone;

  void triggerRouterRedirect() {
    notifyListeners();
  }

  AuthService() {
    _init();
  }

  Future<void> _init() async {
    _auth.authStateChanges().listen((User? user) async {
      _firebaseUser = user;
      if (user != null) {
        // Start real-time listener for user document
        _startUserDocListener(user.uid);
      } else {
        // Cancel listener and clear user data on logout
        _stopUserDocListener();
        _currentUserModel = null;
      }
      _isLoading = false;
      notifyListeners();
    });
  }

  // Start listening to user document changes in real-time
  void _startUserDocListener(String uid) {
    // Cancel any existing listener
    _stopUserDocListener();

    _userDocSubscription = _firestore
        .collection(AppConstants.usersCollection)
        .doc(uid)
        .snapshots()
        .listen(
      (doc) {
        if (doc.exists) {
          final newUserModel = UserModel.fromFirestore(doc);
          // Only notify if data actually changed
          if (_currentUserModel?.subscriptionPlan !=
                  newUserModel.subscriptionPlan ||
              _currentUserModel?.status != newUserModel.status ||
              _currentUserModel?.name != newUserModel.name) {
            debugPrint(
                'User data updated: subscriptionPlan=${newUserModel.subscriptionPlan}');
          }
          _currentUserModel = newUserModel;
          notifyListeners();
        } else {
          _currentUserModel = null;
          notifyListeners();
        }
      },
      onError: (e) {
        debugPrint('Error listening to user document: $e');
      },
    );
  }

  // Stop listening to user document changes
  void _stopUserDocListener() {
    _userDocSubscription?.cancel();
    _userDocSubscription = null;
  }

  Future<void> _fetchUserModel(String uid) async {
    try {
      // First try to get by document ID
      var doc = await _firestore
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .get();

      // If not found, try to query by uid field
      if (!doc.exists) {
        final querySnapshot = await _firestore
            .collection(AppConstants.usersCollection)
            .where('uid', isEqualTo: uid)
            .limit(1)
            .get();

        if (querySnapshot.docs.isNotEmpty) {
          doc = querySnapshot.docs.first;
        }
      }

      if (doc.exists) {
        _currentUserModel = UserModel.fromFirestore(doc);
      } else {
        _currentUserModel = null;
      }
    } catch (e) {
      _error = 'Failed to fetch user data: $e';
      _currentUserModel = null;
    }
  }

  // Normalize phone number by removing spaces, dashes, and parentheses
  String _normalizePhoneNumber(String phone) {
    return phone.replaceAll(RegExp(r'[\s\-\(\)]'), '');
  }

  Future<void> sendOtp(String phoneNumber) async {
    _isLoading = true;
    _error = null;
    _isVerifyingPhone = true;
    notifyListeners();

    // Normalize the phone number
    final normalizedPhone = _normalizePhoneNumber(phoneNumber);
    debugPrint('SendOtp: Checking phone $normalizedPhone');

    try {
      // First, check if this phone number is registered in our system
      // We need to check both normalized and original formats
      final allWorkers = await _firestore
          .collection(AppConstants.usersCollection)
          .where('role', isEqualTo: 'worker')
          .get();

      debugPrint('SendOtp: Found ${allWorkers.docs.length} workers');

      // Find worker with matching phone (normalized comparison)
      final matchingWorker = allWorkers.docs.where((doc) {
        final data = doc.data();
        final storedPhone = data['phone'] as String?;
        if (storedPhone == null) return false;
        return _normalizePhoneNumber(storedPhone) == normalizedPhone;
      }).toList();

      debugPrint('SendOtp: Matching workers = ${matchingWorker.length}');

      if (matchingWorker.isEmpty) {
        _error =
            'Phone number not registered. Please contact your administrator.';
        _isLoading = false;
        notifyListeners();
        return;
      }

      debugPrint('SendOtp: Worker found, calling verifyPhoneNumber...');

      // Use a Completer to wait for the callback
      final completer = Completer<void>();

      // Phone exists in our system, proceed with Firebase phone verification
      await _auth.verifyPhoneNumber(
        phoneNumber: normalizedPhone,
        timeout: const Duration(seconds: AppConstants.otpTimeoutSeconds),
        verificationCompleted: (PhoneAuthCredential credential) async {
          debugPrint('SendOtp: verificationCompleted callback');
          await _signInWithCredential(credential);
          if (!completer.isCompleted) completer.complete();
        },
        verificationFailed: (FirebaseAuthException e) {
          debugPrint('SendOtp: verificationFailed - ${e.message}');
          _error = _getAuthErrorMessage(e);
          _isLoading = false;
          _isVerifyingPhone = false;
          notifyListeners();
          if (!completer.isCompleted) completer.complete();
        },
        codeSent: (String verificationId, int? resendToken) {
          debugPrint('SendOtp: codeSent - verificationId received');
          _verificationId = verificationId;
          _resendToken = resendToken;
          _isLoading = false;
          // Don't call notifyListeners here to avoid router redirect
          // The phone login screen will handle navigation
          if (!completer.isCompleted) completer.complete();
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          debugPrint('SendOtp: codeAutoRetrievalTimeout');
          _verificationId = verificationId;
          if (!completer.isCompleted) completer.complete();
        },
        forceResendingToken: _resendToken,
      );

      // Wait for one of the callbacks to fire
      await completer.future;
      debugPrint('SendOtp: verifyPhoneNumber callback received');
    } catch (e) {
      debugPrint('SendOtp: Exception - $e');
      _error = 'Failed to send OTP: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> verifyOtp(String otp) async {
    if (_verificationId == null) {
      _error = 'Verification ID not found. Please request OTP again.';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: otp,
      );

      await _signInWithCredential(credential);
      return true;
    } catch (e) {
      _error = 'Invalid OTP. Please try again.';
      _isLoading = false;
      _isVerifyingPhone = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> _signInWithCredential(AuthCredential credential) async {
    try {
      final userCredential = await _auth.signInWithCredential(credential);
      _firebaseUser = userCredential.user;

      if (_firebaseUser != null) {
        final profileFound = await _createOrUpdateWorkerProfile(_firebaseUser!);

        if (!profileFound) {
          // Worker not registered - sign out and show error
          await _auth.signOut();
          _firebaseUser = null;
          _isLoading = false;
          _isVerifyingPhone = false;
          _verificationId = null;
          notifyListeners();
          return;
        }

        await _fetchUserModel(_firebaseUser!.uid);
      }

      _isLoading = false;
      _isVerifyingPhone = false;
      _verificationId = null;
      notifyListeners();
    } catch (e) {
      _error = 'Sign in failed: $e';
      _isLoading = false;
      _isVerifyingPhone = false;
      notifyListeners();
    }
  }

  Future<bool> _createOrUpdateWorkerProfile(User user) async {
    final phoneNumber = user.phoneNumber;
    if (phoneNumber == null) {
      _error = 'Phone number not found.';
      return false;
    }

    final normalizedPhone = _normalizePhoneNumber(phoneNumber);

    // First, check if there's an existing worker profile with this phone number
    // (created by admin) - use normalized comparison
    final allWorkers = await _firestore
        .collection(AppConstants.usersCollection)
        .where('role', isEqualTo: 'worker')
        .get();

    final matchingDocs = allWorkers.docs.where((doc) {
      final data = doc.data();
      final storedPhone = data['phone'] as String?;
      if (storedPhone == null) return false;
      return _normalizePhoneNumber(storedPhone) == normalizedPhone;
    }).toList();

    if (matchingDocs.isNotEmpty) {
      // Found existing profile - update it with Firebase Auth UID
      final existingDoc = matchingDocs.first;
      final existingUid = existingDoc.id;
      final existingData = existingDoc.data();

      if (existingUid != user.uid) {
        // Update all tasks assignedTo from old UID to new UID
        final tasksSnapshot = await _firestore
            .collection('tasks')
            .where('assignedTo', isEqualTo: existingUid)
            .get();

        final batch = _firestore.batch();
        for (final taskDoc in tasksSnapshot.docs) {
          batch.update(taskDoc.reference, {'assignedTo': user.uid});
        }
        if (tasksSnapshot.docs.isNotEmpty) {
          await batch.commit();
          debugPrint(
              'Updated ${tasksSnapshot.docs.length} tasks with new worker UID');
        }

        // Update all defects reportedBy from old UID to new UID
        final defectsSnapshot = await _firestore
            .collection('defects')
            .where('reportedBy', isEqualTo: existingUid)
            .get();

        final defectBatch = _firestore.batch();
        for (final defectDoc in defectsSnapshot.docs) {
          defectBatch.update(defectDoc.reference, {'reportedBy': user.uid});
        }
        if (defectsSnapshot.docs.isNotEmpty) {
          await defectBatch.commit();
          debugPrint(
              'Updated ${defectsSnapshot.docs.length} defects with new worker UID');
        }

        // Update existing data and create new document
        existingData['uid'] = user.uid;

        // Create new document with Firebase Auth UID
        await _firestore
            .collection(AppConstants.usersCollection)
            .doc(user.uid)
            .set(existingData);

        // Delete old document
        await _firestore
            .collection(AppConstants.usersCollection)
            .doc(existingUid)
            .delete();
      }
      return true;
    }

    // Check if profile already exists with the correct UID
    final docRef =
        _firestore.collection(AppConstants.usersCollection).doc(user.uid);

    final doc = await docRef.get();

    if (doc.exists) {
      return true;
    }

    // No worker profile found - worker was not registered by admin
    _error =
        'Worker not registered. Please contact your administrator to create your account.';
    return false;
  }

  Future<bool> signInWithEmailPassword(String email, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      _firebaseUser = userCredential.user;

      if (_firebaseUser != null) {
        await _fetchUserModel(_firebaseUser!.uid);

        if (_currentUserModel == null) {
          _error = 'User profile not found. Please contact administrator.';
          await _auth.signOut();
          _firebaseUser = null;
          _isLoading = false;
          notifyListeners();
          return false;
        }

        if (_currentUserModel!.role == 'worker') {
          _error =
              'Workers must use phone authentication. Please use the mobile app.';
          await _auth.signOut();
          _firebaseUser = null;
          _currentUserModel = null;
          _isLoading = false;
          notifyListeners();
          return false;
        }
      }

      _isLoading = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _error = _getAuthErrorMessage(e);
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = 'Sign in failed: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> createUserWithEmailPassword({
    required String email,
    required String password,
    required String name,
    required String role,
    String? managerId,
    String? adminId,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = userCredential.user;

      if (user != null) {
        final newUser = UserModel(
          uid: user.uid,
          name: name,
          email: email,
          role: role,
          managerId: managerId,
          adminId: adminId,
          createdAt: DateTime.now(),
          status: 'active',
        );

        await _firestore
            .collection(AppConstants.usersCollection)
            .doc(user.uid)
            .set(newUser.toFirestore());
      }

      _isLoading = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _error = _getAuthErrorMessage(e);
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = 'Failed to create user: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> signOut() async {
    _isLoading = true;
    notifyListeners();

    try {
      // Stop listening to user document changes
      _stopUserDocListener();

      await _auth.signOut();
      _firebaseUser = null;
      _currentUserModel = null;
      _verificationId = null;
      _resendToken = null;
      _error = null;
    } catch (e) {
      _error = 'Sign out failed: $e';
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<bool> loginWithPhoneAndPin(String phoneNumber, String pin) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final normalizedPhone = _normalizePhoneNumber(phoneNumber);

      // Query for worker with this phone number
      final allWorkers = await _firestore
          .collection(AppConstants.usersCollection)
          .where('role', isEqualTo: 'worker')
          .get();

      final matchingDocs = allWorkers.docs.where((doc) {
        final data = doc.data();
        final storedPhone = data['phone'] as String?;
        if (storedPhone == null) return false;
        return _normalizePhoneNumber(storedPhone) == normalizedPhone;
      }).toList();

      if (matchingDocs.isEmpty) {
        _error =
            'Phone number not registered. Please contact your administrator.';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      final workerDoc = matchingDocs.first;
      final workerData = workerDoc.data();
      final workerId = workerDoc.id;

      // Check if account is locked
      final lockedUntilTimestamp = workerData['lockedUntil'];
      if (lockedUntilTimestamp != null) {
        DateTime lockedUntil;
        if (lockedUntilTimestamp is Timestamp) {
          lockedUntil = lockedUntilTimestamp.toDate();
        } else {
          lockedUntil = DateTime.now();
        }

        if (DateTime.now().isBefore(lockedUntil)) {
          final remainingMinutes =
              lockedUntil.difference(DateTime.now()).inMinutes + 1;
          _error = 'Account locked. Try again in $remainingMinutes minute(s).';
          _isLoading = false;
          notifyListeners();
          return false;
        }
      }

      // Check if account is active
      if (workerData['status'] != 'active') {
        _error = 'Account is inactive. Please contact your administrator.';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      // Verify PIN
      final storedPinHash = workerData['pinHash'] as String?;
      if (storedPinHash == null) {
        _error = 'PIN not set. Please contact your administrator.';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      final enteredPinHash = sha256.convert(utf8.encode(pin)).toString();

      if (enteredPinHash != storedPinHash) {
        // Increment failed attempts
        final failedAttempts = (workerData['failedLoginAttempts'] ?? 0) + 1;
        final updateData = <String, dynamic>{
          'failedLoginAttempts': failedAttempts
        };

        // Lock account after 5 failed attempts for 15 minutes
        if (failedAttempts >= 5) {
          updateData['lockedUntil'] = Timestamp.fromDate(
            DateTime.now().add(const Duration(minutes: 15)),
          );
          _error = 'Too many failed attempts. Account locked for 15 minutes.';
        } else {
          _error = 'Invalid PIN. ${5 - failedAttempts} attempts remaining.';
        }

        await _firestore
            .collection(AppConstants.usersCollection)
            .doc(workerId)
            .update(updateData);

        _isLoading = false;
        notifyListeners();
        return false;
      }

      // PIN is correct - sign in anonymously and link to worker profile
      final userCredential = await _auth.signInAnonymously();
      _firebaseUser = userCredential.user;

      if (_firebaseUser != null) {
        // Reset failed attempts and update UID
        final updateData = {
          'failedLoginAttempts': 0,
          'lockedUntil': FieldValue.delete(),
        };

        // If worker doc ID is different from Firebase Auth UID, migrate the data
        if (workerId != _firebaseUser!.uid) {
          // Copy worker data to new document with Firebase Auth UID
          final newWorkerData = Map<String, dynamic>.from(workerData);
          newWorkerData['uid'] = _firebaseUser!.uid;
          newWorkerData['failedLoginAttempts'] = 0;
          newWorkerData.remove('lockedUntil');

          await _firestore
              .collection(AppConstants.usersCollection)
              .doc(_firebaseUser!.uid)
              .set(newWorkerData);

          // Migrate tasks: update reportedBy from old workerId to new UID
          final tasksSnapshot = await _firestore
              .collection('tasks')
              .where('workerName', isEqualTo: workerData['name'])
              .get();
          for (final taskDoc in tasksSnapshot.docs) {
            await taskDoc.reference.update({'workerUid': _firebaseUser!.uid});
          }

          // Migrate defects: update reportedBy from old workerId to new UID
          final defectsSnapshot = await _firestore
              .collection('defects')
              .where('reportedBy', isEqualTo: workerId)
              .get();
          for (final defectDoc in defectsSnapshot.docs) {
            await defectDoc.reference
                .update({'reportedBy': _firebaseUser!.uid});
          }

          // Delete old document
          await _firestore
              .collection(AppConstants.usersCollection)
              .doc(workerId)
              .delete();
        } else {
          await _firestore
              .collection(AppConstants.usersCollection)
              .doc(workerId)
              .update(updateData);
        }

        // Fetch the user model
        await _fetchUserModel(_firebaseUser!.uid);
      }

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Login failed: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> resetPassword(String email) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _auth.sendPasswordResetEmail(email: email);
      _isLoading = false;
      notifyListeners();
    } on FirebaseAuthException catch (e) {
      _error = _getAuthErrorMessage(e);
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateFcmToken(String token) async {
    if (_firebaseUser == null) return;

    try {
      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(_firebaseUser!.uid)
          .update({'fcmToken': token});

      if (_currentUserModel != null) {
        _currentUserModel = _currentUserModel!.copyWith(fcmToken: token);
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Failed to update FCM token: $e');
    }
  }

  Future<void> updateTelegramBotConfig(
      String botToken, String botUsername) async {
    if (_firebaseUser == null || _currentUserModel == null) return;

    try {
      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(_firebaseUser!.uid)
          .update({
        'telegramBotToken': botToken,
        'telegramBotUsername': botUsername,
      });

      _currentUserModel = _currentUserModel!.copyWith(
        telegramBotToken: botToken,
        telegramBotUsername: botUsername,
      );
      notifyListeners();

      debugPrint('Telegram bot config updated: @$botUsername');
    } catch (e) {
      debugPrint('Failed to update Telegram bot config: $e');
      rethrow;
    }
  }

  Future<void> removeTelegramBotConfig() async {
    if (_firebaseUser == null || _currentUserModel == null) return;

    try {
      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(_firebaseUser!.uid)
          .update({
        'telegramBotToken': FieldValue.delete(),
        'telegramBotUsername': FieldValue.delete(),
        'telegramChatId': FieldValue.delete(),
        'telegramNotifications': false,
      });

      _currentUserModel = _currentUserModel!.copyWith(
        telegramBotToken: null,
        telegramBotUsername: null,
        telegramChatId: null,
        telegramNotifications: false,
      );
      notifyListeners();

      debugPrint('Telegram bot config removed');
    } catch (e) {
      debugPrint('Failed to remove Telegram bot config: $e');
      rethrow;
    }
  }

  Future<void> updateProfile({
    String? name,
    String? profileImageUrl,
  }) async {
    if (_firebaseUser == null || _currentUserModel == null) return;

    _isLoading = true;
    notifyListeners();

    try {
      final updates = <String, dynamic>{};
      if (name != null) updates['name'] = name;
      if (profileImageUrl != null) updates['profileImageUrl'] = profileImageUrl;

      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(_firebaseUser!.uid)
          .update(updates);

      _currentUserModel = _currentUserModel!.copyWith(
        name: name ?? _currentUserModel!.name,
        profileImageUrl: profileImageUrl ?? _currentUserModel!.profileImageUrl,
      );

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = 'Failed to update profile: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  Future<void> refreshUserData() async {
    if (_firebaseUser == null) return;

    try {
      await _fetchUserModel(_firebaseUser!.uid);
      notifyListeners();
    } catch (e) {
      debugPrint('Failed to refresh user data: $e');
    }
  }

  String _getAuthErrorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Invalid email address.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'user-not-found':
        return 'No account found with this email.';
      case 'wrong-password':
        return 'Incorrect password.';
      case 'email-already-in-use':
        return 'An account already exists with this email.';
      case 'weak-password':
        return 'Password is too weak. Please use a stronger password.';
      case 'invalid-phone-number':
        return 'Invalid phone number format.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'invalid-verification-code':
        return 'Invalid OTP code.';
      case 'invalid-verification-id':
        return 'Verification session expired. Please request a new OTP.';
      default:
        return e.message ?? 'An error occurred. Please try again.';
    }
  }
}
