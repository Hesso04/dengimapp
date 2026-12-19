import 'dart:async';
import 'package:flutter/material.dart';
import '../../features/auth/models/user_profile.dart';
import '../../features/auth/services/profile_service.dart';
import '../utils/log_service.dart';

class UserProvider extends ChangeNotifier {
  UserProfile? _currentUser;
  bool _isLoading = false;
  bool _profileMissing = false;
  bool _loadHadNetworkError = false;
  StreamSubscription<UserProfile?>? _profileSubscription;

  UserProfile? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  bool get profileMissing => _profileMissing;
  bool get loadHadNetworkError => _loadHadNetworkError;

  final ProfileService _profileService = ProfileService();

  Future<void> loadCurrentUser() async {
    _isLoading = true;
    notifyListeners();

    try {
      final status = await _profileService.fetchCurrentProfileStatus();
      _currentUser = status.profile ?? _currentUser;
      _profileMissing = status.missing;
      _loadHadNetworkError = status.networkError;

      _profileSubscription?.cancel();
      _profileSubscription = _profileService.getProfileStream().listen(
        (profile) {
          if (profile != null) {
            _currentUser = profile;
            _profileMissing = false;
            _loadHadNetworkError = false;
            notifyListeners();
          }
        },
        onError: (e) {
          LogService.e("Profile stream error", e);
        },
      );

      LogService.i("User profile monitoring started: ${_currentUser?.name} (missing: $_profileMissing, netErr: $_loadHadNetworkError)");
    } catch (e) {
      _loadHadNetworkError = true;
      LogService.e("Error loading user profile", e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _profileSubscription?.cancel();
    super.dispose();
  }

  void updateProfile(UserProfile profile) {
    _currentUser = profile;
    _profileMissing = false;
    notifyListeners();
  }

  void clearUser() {
    _profileSubscription?.cancel();
    _profileSubscription = null;
    _currentUser = null;
    _profileMissing = false;
    _loadHadNetworkError = false;
    notifyListeners();
  }
}
