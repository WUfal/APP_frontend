import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/course_module.dart';

class ApiService {
  // *** 关键地址 ***
  // 如果你用的是Android模拟器, 用 '10.0.2.2' 来访问你电脑的 localhost
  // 如果是iOS模拟器, 用 'localhost' 或 '127.0.0.1'
  // TODO: 确保你的Java后端端口是 8080
  static const String _baseUrl = "http://10.0.2.2:8080/api/v1";

  Future<List<ModuleGroup>> fetchAdvancedModules() async {
    final response = await http.get(Uri.parse('$_baseUrl/modules/advanced'));

    if (response.statusCode == 200) {
      // 必须处理UTF-8编码，否则中文会乱码
      String responseBody = utf8.decode(response.bodyBytes);
      List<dynamic> jsonList = jsonDecode(responseBody);

      return jsonList
          .map((jsonItem) => ModuleGroup.fromJson(jsonItem))
          .toList();
    } else {
      throw Exception('Failed to load modules. Status code: ${response.statusCode}');
    }
  }
  Future<ModuleDetail> fetchModuleDetail(String moduleId) async {
    final response = await http.get(Uri.parse('$_baseUrl/modules/advanced/$moduleId'));

    if (response.statusCode == 200) {
      String responseBody = utf8.decode(response.bodyBytes);
      Map<String, dynamic> jsonMap = jsonDecode(responseBody);

      return ModuleDetail.fromJson(jsonMap);
    } else {
      throw Exception('Failed to load module detail. Status code: ${response.statusCode}');
    }
  }

}

