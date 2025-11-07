import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/course_module.dart';
import '../models/project.dart';
import '../models/algorithm.dart';
import '../models/beginner_level.dart';
import '../models/quiz.dart';
import '../models/beginner_logic_problem.dart';
import '../models/bookmark.dart';
class ApiService {
  static const String _baseUrl = "http://10.0.2.2:8080/api/v1";

  // --- 辅助方法：创建带 Token 的请求头 ---
  Map<String, String> _getHeaders(String? token) {
    Map<String, String> headers = {
      'Content-Type': 'application/json; charset=UTF-8',
    };
    if (token != null) {
      headers['Authorization'] = 'Bearer $token'; // 关键：添加“门禁卡”
    }
    return headers;
  }

  // --- 1. Course Modules (已修改) ---
  Future<List<ModuleGroup>> fetchAdvancedModules(String? token) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/modules/advanced'),
      headers: _getHeaders(token), // <--- 传递请求头
    );

    if (response.statusCode == 200) {
      String responseBody = utf8.decode(response.bodyBytes);
      List<dynamic> jsonList = jsonDecode(responseBody);
      return jsonList.map((jsonItem) => ModuleGroup.fromJson(jsonItem)).toList();
    } else {
      throw Exception('Failed to load modules. Status code: ${response.statusCode}');
    }
  }

  Future<ModuleDetail> fetchModuleDetail(String? token, String moduleId) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/modules/advanced/$moduleId'),
      headers: _getHeaders(token), // <--- 传递请求头
    );

    if (response.statusCode == 200) {
      String responseBody = utf8.decode(response.bodyBytes);
      Map<String, dynamic> jsonMap = jsonDecode(responseBody);
      return ModuleDetail.fromJson(jsonMap);
    } else {
      throw Exception('Failed to load module detail. Status code: ${response.statusCode}');
    }
  }

  // --- 2. Projects (已修改) ---
  Future<List<ProjectSummary>> fetchProjects(String? token) async {
    await Future.delayed(const Duration(seconds: 1));
    final response = await http.get(
      Uri.parse('$_baseUrl/projects'),
      headers: _getHeaders(token), // <--- 传递请求头
    );

    if (response.statusCode == 200) {
      String responseBody = utf8.decode(response.bodyBytes);
      List<dynamic> jsonList = jsonDecode(responseBody);
      return jsonList.map((jsonItem) => ProjectSummary.fromJson(jsonItem)).toList();
    } else {
      throw Exception('Failed to load projects');
    }
  }

  Future<ProjectDetail> fetchProjectDetail(String? token, String projectId) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/projects/$projectId'),
      headers: _getHeaders(token), // <--- 传递请求头
    );

    if (response.statusCode == 200) {
      String responseBody = utf8.decode(response.bodyBytes);
      Map<String, dynamic> jsonMap = jsonDecode(responseBody);
      return ProjectDetail.fromJson(jsonMap);
    } else {
      throw Exception('Failed to load project detail');
    }
  }

  // --- 3. Algorithms (已修改) ---
  Future<List<AlgorithmSummary>> fetchAlgorithms(String? token) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/algorithms'),
      headers: _getHeaders(token), // <--- 传递请求头
    );

    if (response.statusCode == 200) {
      String responseBody = utf8.decode(response.bodyBytes);
      List<dynamic> jsonList = jsonDecode(responseBody);
      return jsonList.map((jsonItem) => AlgorithmSummary.fromJson(jsonItem)).toList();
    } else {
      throw Exception('Failed to load algorithms');
    }
  }

  Future<AlgorithmDetail> fetchAlgorithmDetail(String? token, String problemId) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/algorithms/$problemId'),
      headers: _getHeaders(token), // <--- 传递请求头
    );

    if (response.statusCode == 200) {
      String responseBody = utf8.decode(response.bodyBytes);
      Map<String, dynamic> jsonMap = jsonDecode(responseBody);
      return AlgorithmDetail.fromJson(jsonMap);
    } else {
      throw Exception('Failed to load algorithm detail');
    }
  }
  static const String _userBaseUrl = "http://10.0.2.2:8080/api/user";

  Future<bool> saveUserPath(String token, String path) async {
    final response = await http.post(
      Uri.parse('$_userBaseUrl/path'), // <--- (注意 URL)
      headers: _getHeaders(token), // <--- (必须带 Token)
      body: jsonEncode({
        'path': path // "BEGINNER" 或 "ADVANCED"
      }),
    );

    if (response.statusCode == 200) {
      return true;
    } else {
      throw Exception('Failed to save user path. Status code: ${response.statusCode}');
    }
  }
// --- ⬇️ A 路径 (Beginner) API ⬇️ ---

  /**
   * API 1: 获取所有 A 路径的大关卡
   */
  Future<List<BeginnerLevelDto>> fetchBeginnerLevels(String? token) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/beginner/levels'), // <--- (注意 URL)
      headers: _getHeaders(token), // <--- (带 Token)
    );

    if (response.statusCode == 200) {
      String responseBody = utf8.decode(response.bodyBytes);
      List<dynamic> jsonList = jsonDecode(responseBody);
      return jsonList.map((jsonItem) => BeginnerLevelDto.fromJson(jsonItem)).toList();
    } else {
      throw Exception('Failed to load beginner levels');
    }
  }

  /**
   * API 2: 获取单个 A 路径的小关卡详情
   * (注意：我们复用 B 路径的 ModuleDetail 模型)
   */
  Future<ModuleDetail> fetchBeginnerLessonDetail(String? token, int lessonId) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/beginner/lesson/$lessonId'), // <--- (注意 URL)
      headers: _getHeaders(token), // <--- (带 Token)
    );

    if (response.statusCode == 200) {
      String responseBody = utf8.decode(response.bodyBytes);
      Map<String, dynamic> jsonMap = jsonDecode(responseBody);
      return ModuleDetail.fromJson(jsonMap); // 复用 ModuleDetail 模型
    } else {
      throw Exception('Failed to load lesson detail');
    }
  }
// --- ⬆️ A 路径 API 结束 ⬆️ ---
// --- ⬇️ 沙盒 (Sandbox) API ⬇️ ---

   /**
   *   API: 运行代码
   *   返回一个 Map, e.g., {"output": "...", "error": "..."}
    */
  Future<Map<String, dynamic>> runCode(String? token, String code) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/sandbox/run'), // <--- (注意 URL)
      headers: _getHeaders(token), // <--- (必须带 Token)
      body: jsonEncode({
        'code': code
      }),
    );

    if (response.statusCode == 200) {
      // 成功 (即使有编译错误，也算 200 成功)
      String responseBody = utf8.decode(response.bodyBytes);
      return jsonDecode(responseBody) as Map<String, dynamic>;
    } else {
      // 网络或服务器内部错误
      throw Exception('Failed to run code. Status code: ${response.statusCode}');
    }
  }
// --- ⬆️ API 结束 ⬆️ ---
// --- ⬇️ A 路径 (Quiz) API ⬇️ ---

  /**
   * API 1: 获取所有测验章节
   */
  Future<List<QuizChapterSummary>> fetchQuizChapters(String? token) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/quiz/chapters'), // <--- (注意 URL)
      headers: _getHeaders(token),
    );
    if (response.statusCode == 200) {
      String responseBody = utf8.decode(response.bodyBytes);
      List<dynamic> jsonList = jsonDecode(responseBody);
      return jsonList.map((jsonItem) => QuizChapterSummary.fromJson(jsonItem)).toList();
    } else {
      throw Exception('Failed to load quiz chapters');
    }
  }

  /**
   * API 2: 获取单个章节的所有问题
   */
  Future<List<QuizQuestionDto>> fetchQuizQuestions(String? token, int chapterId) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/quiz/chapter/$chapterId'), // <--- (注意 URL)
      headers: _getHeaders(token),
    );
    if (response.statusCode == 200) {
      String responseBody = utf8.decode(response.bodyBytes);
      List<dynamic> jsonList = jsonDecode(responseBody);
      return jsonList.map((jsonItem) => QuizQuestionDto.fromJson(jsonItem)).toList();
    } else {
      throw Exception('Failed to load quiz questions');
    }
  }

  /**
   * API 3: 提交测验答案
   * (answers: { 1: 2, 3: 10, ... } -> Key: questionId, Value: selectedOptionId)
   */
  Future<QuizResultResponse> submitQuiz(String? token, int chapterId, Map<int, int> answers) async {

    // (将 Map<int, int> 转换为 Map<String, int> 以匹配 JSON)
    final Map<String, int> stringKeyAnswers = answers.map((key, value) => MapEntry(key.toString(), value));

    final response = await http.post(
      Uri.parse('$_baseUrl/quiz/chapter/$chapterId/submit'), // <--- (注意 URL)
      headers: _getHeaders(token),
      body: jsonEncode({
        'answers': stringKeyAnswers
      }),
    );

    if (response.statusCode == 200) {
      String responseBody = utf8.decode(response.bodyBytes);
      return QuizResultResponse.fromJson(jsonDecode(responseBody));
    } else {
      throw Exception('Failed to submit quiz');
    }
  }
// --- ⬆️ A 路径 API 结束 ⬆️ ---
// --- ⬇️ A 路径 (Beginner Logic) API ⬇️ ---

  /**
   * API 1: 获取所有编程逻辑题
   */
  Future<List<BeginnerLogicProblemSummary>> fetchLogicProblems(String? token) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/beginner/logic/problems'), // <--- (注意 URL)
      headers: _getHeaders(token),
    );
    if (response.statusCode == 200) {
      String responseBody = utf8.decode(response.bodyBytes);
      List<dynamic> jsonList = jsonDecode(responseBody);
      return jsonList.map((jsonItem) => BeginnerLogicProblemSummary.fromJson(jsonItem)).toList();
    } else {
      throw Exception('Failed to load logic problems');
    }
  }

  /**
   * API 2: 获取单个编程逻辑题详情
   */
  Future<BeginnerLogicProblemDetail> fetchLogicProblemDetail(String? token, int problemId) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/beginner/logic/problem/$problemId'), // <--- (注意 URL)
      headers: _getHeaders(token),
    );
    if (response.statusCode == 200) {
      String responseBody = utf8.decode(response.bodyBytes);
      return BeginnerLogicProblemDetail.fromJson(jsonDecode(responseBody));
    } else {
      throw Exception('Failed to load logic problem detail');
    }
  }
// --- ⬆️ A 路径 API 结束 ⬆️ ---
// --- ⬇️ AI 聊天 (Chat) API ⬇️ ---

  /**
   * API: 与 AI 聊天
   * 返回一个 Map, e.g., {"reply": "..."}
   */
  Future<Map<String, dynamic>> chatWithAi(String? token, String message, String? context) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/ai/chat'),
      headers: _getHeaders(token),
      body: jsonEncode({
        'message': message,
        'context': context // <--- (新增) 传递上下文
      }),
    );

    if (response.statusCode == 200) {
      // 成功
      String responseBody = utf8.decode(response.bodyBytes);
      return jsonDecode(responseBody) as Map<String, dynamic>;
    } else {
      // 网络或服务器内部错误
      throw Exception('Failed to chat with AI. Status code: ${response.statusCode}');
    }
  }
// --- ⬆️ API 结束 ⬆️ ---
// --- ⬇️ 收藏夹 (Bookmark) API ⬇️ ---

  /**
   * API 1: 获取所有收藏
   */
  Future<List<Bookmark>> fetchBookmarks(String? token) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/bookmarks'), // <--- (注意 URL)
      headers: _getHeaders(token),
    );
    if (response.statusCode == 200) {
      String responseBody = utf8.decode(response.bodyBytes);
      List<dynamic> jsonList = jsonDecode(responseBody);
      return jsonList.map((jsonItem) => Bookmark.fromJson(jsonItem)).toList();
    } else {
      throw Exception('Failed to load bookmarks');
    }
  }

  /**
   * API 2: 添加一个新收藏
   */
  Future<Bookmark> addBookmark(String? token, String type, String id, String title) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/bookmarks'), // <--- (注意 URL)
      headers: _getHeaders(token),
      body: jsonEncode({
        'type': type,
        'id': id,
        'title': title,
      }),
    );
    if (response.statusCode == 200) {
      String responseBody = utf8.decode(response.bodyBytes);
      return Bookmark.fromJson(jsonDecode(responseBody));
    } else {
      throw Exception('Failed to add bookmark');
    }
  }

  /**
   * API 3: 删除一个收藏
   */
  Future<void> removeBookmark(String? token, String type, String id) async {
    final response = await http.delete(
      // (注意 URL 和 Query Parameters)
      Uri.parse('$_baseUrl/bookmarks?type=$type&id=$id'),
      headers: _getHeaders(token),
    );

    if (response.statusCode != 204) {
      throw Exception('Failed to remove bookmark');
    }
    // (204 No Content, 成功时没有 body)
  }
// --- ⬆️ A 路径 API 结束 ⬆️ ---
// --- ⬇️ A 路径 (Progress) API ⬇️ ---

  /**
   * API 4: 获取所有已完成的关卡 ID
   */
  Future<Set<int>> fetchCompletedLessonIds(String? token) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/beginner/progress/ids'),
      headers: _getHeaders(token),
    );
    if (response.statusCode == 200) {
      String responseBody = utf8.decode(response.bodyBytes);
      List<dynamic> jsonList = jsonDecode(responseBody);
      return jsonList.map((id) => id as int).toSet();
    } else {
      throw Exception('Failed to load progress');
    }
  }

  /**
   * API 5: 标记关卡为已完成
   */
  Future<void> markLessonAsComplete(String? token, int lessonId) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/beginner/lesson/$lessonId/complete'),
      headers: _getHeaders(token),
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to mark lesson as complete');
    }
  }
// --- ⬆️ A 路径 API 结束 ⬆️ ---
}
