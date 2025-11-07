import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../services/api_service.dart'; // <--- (确保导入)

class AuthService with ChangeNotifier {

  final _storage = const FlutterSecureStorage();
  // (新增) ApiService 实例，用于调用 saveUserPath
  final ApiService _apiService = ApiService();

  // 1. (修改) 内部状态
  String? _token;
  String? _selectedPath;
  bool _isAuthenticated = false;
  bool _isLoading = true; // (保持 isLoading)

  // 2. (修改) Getters
  String? get token => _token;
  String? get selectedPath => _selectedPath;
  bool get isAuthenticated => _isAuthenticated;
  bool get isLoading => _isLoading; // (保持 isLoading)

  // 3. (修改) 键名 (Keys)
  static const String _tokenKey = 'jwt_token';
  static const String _pathKey = 'user_path';

  AuthService() {
    initAuth();
  }

  Future<void> initAuth() async {
    _token = await _storage.read(key: _tokenKey);
    _selectedPath = await _storage.read(key: _pathKey);

    if (_token != null) {
      _isAuthenticated = true;
    } else {
      _isAuthenticated = false;
      _selectedPath = null;
    }

    _isLoading = false; // (保持 isLoading)
    notifyListeners();
  }

  // 5. (修改) 登录方法现在需要接收 path
  Future<void> login(String token, String? path) async {
    await _storage.write(key: _tokenKey, value: token);
    if (path != null) {
      await _storage.write(key: _pathKey, value: path);
    } else {
      await _storage.delete(key: _pathKey);
    }

    _token = token;
    _selectedPath = path;
    _isAuthenticated = true;

    notifyListeners();
  }

  // 6. (修改) 退出登录
  Future<void> logout() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _pathKey);

    _token = null;
    _selectedPath = null;
    _isAuthenticated = false;

    notifyListeners();
  }

  // 7. (新增) 一个新方法，用于稍后“选择路径”
  Future<void> updatePath(String path) async {
    if (!_isAuthenticated) return; // 必须是登录状态

    await _storage.write(key: _pathKey, value: path);
    _selectedPath = path;
    notifyListeners(); // 广播路径已更新
  }

  // --- ⬇️ (关键新增) A/B 路径切换逻辑 ⬇️ ---
  Future<void> switchPath() async {
    if (!_isAuthenticated || _token == null) return; // (安全检查)

    // 1. 确定新路径
    final String newPath = (_selectedPath == "BEGINNER") ? "ADVANCED" : "BEGINNER";

    try {
      // 2. (调用 API) 保存到后端
      // --- ⬇️ (这就是修复) ⬇️ ---
      await _apiService.saveUserPath(_token!, newPath);
      // --- ⬆️ (修复结束) ⬆️ ---

      // 3. (调用内部方法) 更新本地状态
      await updatePath(newPath);

    } catch (e) {
      print("Failed to switch path: $e");
      // (TODO: 我们可以向用户显示一个 SnackBar 错误提示)
    }
  }
}