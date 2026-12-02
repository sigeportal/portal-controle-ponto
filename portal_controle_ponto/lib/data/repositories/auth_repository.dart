import 'package:flutter/foundation.dart';
import '../../domain/models/employee.dart';
import '../services/api_client.dart';
import '../services/token_storage.dart';

class AuthRepository extends ChangeNotifier {
  AuthRepository({
    required ApiClient apiClient,
    required TokenStorage tokenStorage,
  })  : _apiClient = apiClient,
        _tokenStorage = tokenStorage;

  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;

  Employee? _currentUser;
  Employee? get currentUser => _currentUser;

  bool _initialized = false;
  bool get isInitialized => _initialized;

  bool get isAuthenticated => _currentUser != null;
  bool get isAdmin => _currentUser?.isAdmin ?? false;

  Future<void> restoreSession() async {
    try {
      final token = await _tokenStorage.readToken();
      if (token != null && token.isNotEmpty) {
        _apiClient.setToken(token);
        final res = await _apiClient.getJson('/api/auth/me');
        _currentUser = Employee.fromJson(res['user'] as Map<String, dynamic>);
      }
    } catch (_) {
      _apiClient.setToken(null);
      await _tokenStorage.clearToken();
      _currentUser = null;
    } finally {
      _initialized = true;
      notifyListeners();
    }
  }

  Future<Employee> login(String username, String password) async {
    final res = await _apiClient.postJson('/api/auth/login', {
      'username': username.trim(),
      'password': password,
    });
    final token = res['token'] as String;
    final user = Employee.fromJson(res['user'] as Map<String, dynamic>);
    _apiClient.setToken(token);
    await _tokenStorage.saveToken(token);
    _currentUser = user;
    notifyListeners();
    return user;
  }

  Future<void> verifyAdminPassword(String password) async {
    await _apiClient.postJson('/api/auth/verify-admin-password', {
      'password': password,
    });
  }

  Future<void> refreshMe() async {
    final res = await _apiClient.getJson('/api/auth/me');
    _currentUser = Employee.fromJson(res['user'] as Map<String, dynamic>);
    notifyListeners();
  }

  Future<void> logout() async {
    _apiClient.setToken(null);
    await _tokenStorage.clearToken();
    _currentUser = null;
    notifyListeners();
  }
}
