import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/firebase/auth_service.dart';
import '../services/firebase/firestore_service.dart';
import '../models/user_model.dart';

enum AuthStatus {
  initial,
  loading,
  authenticated,
  unauthenticated,
  error,
}

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  final FirestoreService _firestoreService = FirestoreService();

  AuthStatus _status = AuthStatus.initial;
  UserModel? _user;
  String? _errorMessage;
  StreamSubscription<User?>? _authSubscription;
  StreamSubscription<UserModel?>? _userSubscription;

  AuthStatus get status => _status;
  UserModel? get user => _user;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _status == AuthStatus.authenticated;
  bool get isLoading => _status == AuthStatus.loading;
  String? get userId => _authService.userId;

  AuthProvider() {
    _init();
  }

  void _init() {
    _authSubscription = _authService.authStateChanges.listen((firebaseUser) {
      if (firebaseUser != null) {
        _loadUserData(firebaseUser.uid);
      } else {
        _user = null;
        _status = AuthStatus.unauthenticated;
        _userSubscription?.cancel();
        notifyListeners();
      }
    });
  }

  void _loadUserData(String userId) {
    _userSubscription?.cancel();
    _userSubscription = _firestoreService.getUserStream(userId).listen(
      (userData) async {
        if (userData == null) {
          // User document doesn't exist yet — create it
          final firebaseUser = _authService.currentUser;
          if (firebaseUser != null) {
            try {
              await _firestoreService.createUserDocument(
                userId: firebaseUser.uid,
                email: firebaseUser.email ?? '',
                name: firebaseUser.displayName ?? 'User',
              );
              // The stream will fire again with the new document
              return;
            } catch (e) {
              _errorMessage = e.toString();
              _status = AuthStatus.error;
              notifyListeners();
              return;
            }
          }
        }
        _user = userData;
        _status = AuthStatus.authenticated;
        notifyListeners();
      },
      onError: (error) {
        _errorMessage = error.toString();
        _status = AuthStatus.error;
        notifyListeners();
      },
    );
  }

  Future<bool> signIn(String email, String password) async {
    _status = AuthStatus.loading;
    _errorMessage = null;
    notifyListeners();

    final result = await _authService.signInWithEmailAndPassword(email, password);

    if (result.isSuccess) {
      return true;
    } else {
      _errorMessage = result.errorMessage;
      _status = AuthStatus.error;
      notifyListeners();
      return false;
    }
  }

  Future<bool> register({
    required String email,
    required String password,
    required String name,
  }) async {
    _status = AuthStatus.loading;
    _errorMessage = null;
    notifyListeners();

    final result = await _authService.registerWithEmailAndPassword(
      email: email,
      password: password,
      name: name,
    );

    if (result.isSuccess) {
      return true;
    } else {
      _errorMessage = result.errorMessage;
      _status = AuthStatus.error;
      notifyListeners();
      return false;
    }
  }

  Future<bool> resetPassword(String email) async {
    _status = AuthStatus.loading;
    _errorMessage = null;
    notifyListeners();

    final result = await _authService.resetPassword(email);

    _status = AuthStatus.unauthenticated;
    notifyListeners();

    if (result.isSuccess) {
      return true;
    } else {
      _errorMessage = result.errorMessage;
      return false;
    }
  }

  Future<void> signOut() async {
    _status = AuthStatus.loading;
    notifyListeners();

    await _authService.signOut();
    _user = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  Future<bool> updateProfile({
    String? name,
    String? profession,
    String? photoUrl,
    int? availableTimePerDay,
    Map<String, dynamic>? preferences,
  }) async {
    if (_user == null) return false;

    try {
      final updates = <String, dynamic>{};

      if (name != null) updates['name'] = name;
      if (profession != null) updates['profession'] = profession;
      if (photoUrl != null) updates['photoUrl'] = photoUrl;
      if (availableTimePerDay != null) updates['availableTimePerDay'] = availableTimePerDay;
      if (preferences != null) updates['preferences'] = preferences;

      await _firestoreService.updateUserDocument(_user!.id, updates);

      if (name != null) {
        await _authService.updateProfile(displayName: name);
      }
      if (photoUrl != null) {
        await _authService.updateProfile(photoUrl: photoUrl);
      }

      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> completeOnboarding({
    required String mainGoal,
    required String profession,
    required int availableTimePerDay,
  }) async {
    print('completeOnboarding called');
    if (_user == null) {
      print('User is null, cannot complete onboarding');
      return false;
    }

    print('Setting loading state...');
    _status = AuthStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      print('Updating user document with userId: ${_user!.id}');
      await _firestoreService.updateUserDocument(_user!.id, {
        'profession': profession,
        'availableTimePerDay': availableTimePerDay,
        'preferences': {
          'mainGoal': mainGoal,
          'onboardingCompleted': true,
        },
      });
      
      print('User document updated successfully');
      _status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } catch (e) {
      print('Error completing onboarding: $e');
      _errorMessage = e.toString();
      _status = AuthStatus.error;
      notifyListeners();
      return false;
    }
  }

  bool get hasCompletedOnboarding {
    if (_user == null) return false;
    return _user!.preferences['onboardingCompleted'] == true;
  }

  Future<bool> updateAvailableTime(int minutes) async {
    return updateProfile(availableTimePerDay: minutes);
  }

  Future<bool> deleteAccount() async {
    _status = AuthStatus.loading;
    notifyListeners();

    final result = await _authService.deleteAccount();

    if (result.isSuccess) {
      _user = null;
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return true;
    } else {
      _errorMessage = result.errorMessage;
      _status = AuthStatus.authenticated;
      notifyListeners();
      return false;
    }
  }

  void clearError() {
    _errorMessage = null;
    if (_status == AuthStatus.error) {
      _status = _user != null ? AuthStatus.authenticated : AuthStatus.unauthenticated;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _userSubscription?.cancel();
    super.dispose();
  }
}
