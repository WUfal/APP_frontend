import 'dart:convert';
import 'package:http/http.dart' as http;
import '../services/api_service.dart';
class AuthApiService {

  // 注意：baseUrl 指向 /api/auth (非 /api/v1)
  static const String _baseUrl = "http://10.0.2.2:8080/api/auth";

  // 1. 注册方法
  Future<Map<String, dynamic>> register(String username, String password) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/register'),
      headers: {'Content-Type': 'application/json; charset=UTF-8'},
      body: jsonEncode({
        'username': username,
        'password': password,
      }),
    );

    if (response.statusCode == 200) {
      return {'success': true, 'message': response.body};
    } else {
      // 返回失败信息 (e.g., "Username is already taken!")
      return {'success': false, 'message': response.body};
    }
  }

  // 2. 登录方法
  Future<Map<String, dynamic>> login(String username, String password) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/login'),
      headers: {'Content-Type': 'application/json; charset=UTF-8'},
      body: jsonEncode({
        'username': username,
        'password': password,
      }),
    );

    if (response.statusCode == 200) {
      // 登录成功，返回包含 Token 的 Map
      final Map<String, dynamic> responseData = jsonDecode(response.body);
      return {
        'success': true,
        'token': responseData['token'],
        'selectedPath': responseData['selectedPath'] // <--- (新增)
      };
      // --- ⬆️ 修改结束 ⬆️ ---

    } else {
      // 登录失败
      return {'success': false, 'message': '用户名或密码错误'};
    }
  }
}