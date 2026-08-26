import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/storage_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService;
  final StorageService _storageService;

  UserModel? _currentUser;
  bool _isLoading = false;
  bool _isCheckingInitialState = true;
  bool _hasAdminInDatabase = true;
  String? _errorMessage;
  List<UserModel> _allUsers = [];

  AuthProvider(this._authService, this._storageService);

  UserModel? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get isAdmin => _currentUser?.isAdmin ?? false;
  bool get isLoading => _isLoading;
  bool get isCheckingInitialState => _isCheckingInitialState;
  bool get hasAdminInDatabase => _hasAdminInDatabase;
  String? get errorMessage => _errorMessage;
  List<UserModel> get allUsers => _allUsers;

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  /// Initializes auth state on startup:
  /// 1. Checks if database has any admin users.
  /// 2. Restores persistent session from SharedPreferences if available.
  Future<void> initializeAuth() async {
    _isCheckingInitialState = true;
    notifyListeners();

    try {
      final hasAdmin = await _authService.hasAnyAdmin();
      _hasAdminInDatabase = hasAdmin;

      final savedUser = _storageService.getSavedUserSession();
      if (savedUser != null) {
        _currentUser = savedUser;
        // Pre-fetch users list in background
        fetchUsers();
      }
    } catch (e) {
      debugPrint('Auth initialization error: $e');
    } finally {
      _isCheckingInitialState = false;
      notifyListeners();
    }
  }

  /// Authenticates user with username or email.
  Future<bool> login(String identifier, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final user = await _authService.login(
        identifier: identifier,
        password: password,
      );

      _currentUser = user;
      await _storageService.saveUserSession(user);
      _isLoading = false;
      notifyListeners();

      fetchUsers();
      return true;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString().replaceFirst('TursoException: ', '');
      notifyListeners();
      return false;
    }
  }

  /// Registers the initial Master Admin account.
  Future<bool> registerInitialAdmin({
    required String email,
    required String username,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final adminUser = await _authService.registerInitialAdmin(
        email: email,
        username: username,
        password: password,
      );

      _currentUser = adminUser;
      _hasAdminInDatabase = true;
      await _storageService.saveUserSession(adminUser);
      _isLoading = false;
      notifyListeners();

      fetchUsers();
      return true;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString().replaceFirst('TursoException: ', '');
      notifyListeners();
      return false;
    }
  }

  /// Admin creates a standard user or additional admin account.
  Future<bool> createUser({
    required String email,
    required String username,
    required String password,
    String role = 'user',
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _authService.createUser(
        email: email,
        username: username,
        password: password,
        role: role,
      );

      await fetchUsers();
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString().replaceFirst('TursoException: ', '');
      notifyListeners();
      return false;
    }
  }

  /// Admin promotes an existing user account to Admin.
  Future<bool> promoteToAdmin(String emailOrUsername) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _authService.promoteToAdmin(emailOrUsername);
      await fetchUsers();
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString().replaceFirst('TursoException: ', '');
      notifyListeners();
      return false;
    }
  }

  /// Fetches all registered users for dropdown selection and admin management.
  Future<void> fetchUsers() async {
    try {
      _allUsers = await _authService.getAllUsers();
      notifyListeners();
    } catch (e) {
      debugPrint('Error fetching users: $e');
    }
  }

  /// Admin deletes a user account.
  Future<bool> deleteUser(String userId) async {
    try {
      await _authService.deleteUser(userId);
      await fetchUsers();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('TursoException: ', '');
      notifyListeners();
      return false;
    }
  }

  /// Logs out the user and clears stored session.
  Future<void> logout() async {
    _currentUser = null;
    await _storageService.clearUserSession();
    notifyListeners();
  }
}
