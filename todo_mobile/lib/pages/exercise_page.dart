import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';

// 导入所有需要的模型
import '../models/quiz.dart';
import '../models/beginner_logic_problem.dart';

// 导入所有需要的 Provider 和 Service
import '../providers/auth_service.dart';
import '../services/api_service.dart';

// 导入所有需要跳转的页面
import 'quiz_page.dart';
import 'logic_problem_detail_page.dart';

// 导入打磨用的 Widgets
import '../widgets/skeleton_loader.dart';
import '../widgets/placeholder_widget.dart';

/// [A路径-练习] Tab的真实页面 (包含 TabBar)
class ExercisePage extends StatelessWidget {
  const ExercisePage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2, // 2个 Tab
      child: Scaffold(
        appBar: AppBar(
          title: const Text('练习 (Exercises)'),
          bottom: const TabBar(
            tabs: [
              Tab(text: '知识测验'),
              Tab(text: '编程逻辑'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            // Tab 1: 知识测验
            QuizChapterList(),

            // Tab 2: 编程逻辑
            LogicProblemList(),
          ],
        ),
      ),
    );
  }
}

/// (辅助 Widget) 知识测验 Tab 的内容
class QuizChapterList extends StatefulWidget {
  const QuizChapterList({Key? key}) : super(key: key);
  @override
  State<QuizChapterList> createState() => _QuizChapterListState();
}

// --- ⬇️ (关键修复) 1. 混入 (with) AutomaticKeepAliveClientMixin ⬇️ ---
class _QuizChapterListState extends State<QuizChapterList> with AutomaticKeepAliveClientMixin {

  // 2. (保持存活)
  @override
  bool get wantKeepAlive => true;

  Future<List<QuizChapterSummary>>? _chaptersFuture;
  late ApiService _apiService;
  String? _token;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _apiService = Provider.of<ApiService>(context, listen: false);
    final String? currentToken = Provider.of<AuthService>(context, listen: false).token;

    if (_chaptersFuture == null || _token != currentToken) {
      _token = currentToken;
      _loadData();
    }
  }

  // (加载数据)
  Future<void> _loadData() async {
    setState(() {
      _chaptersFuture = _apiService.fetchQuizChapters(_token);
    });
  }

  // 4. (修改) _onRefresh 也会使用 _apiService 实例
  Future<void> _onRefresh() async {
    _chaptersFuture = _apiService.fetchQuizChapters(_token); // (移除 setState)
    await _chaptersFuture;
    setState(() {}); // (刷新 UI)
  }
  // (重试)
  void _retry() {
    _loadData();
  }

  // (骨架屏)
  Widget _buildLoadingShimmer() {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return Shimmer.fromColors(
      baseColor: isDarkMode ? Colors.grey[800]! : Colors.grey[300]!,
      highlightColor: isDarkMode ? Colors.grey[700]! : Colors.grey[100]!,
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        children: const [
          ListTileSkeleton(),
          ListTileSkeleton(),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // 3. (调用 super.build)
    super.build(context);

    return FutureBuilder<List<QuizChapterSummary>>(
      future: _chaptersFuture,
      builder: (context, snapshot) {

        // 1. 加载中
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildLoadingShimmer();
        }

        // 2. 失败
        if (snapshot.hasError) {
          return PlaceholderWidget(
            icon: Icons.error_outline,
            title: '加载失败',
            message: '无法连接到服务器。请检查你的网络连接。\n(${snapshot.error})',
            onRetry: _retry,
          );
        }

        // 3. 空状态
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const PlaceholderWidget(
            icon: Icons.quiz_outlined,
            title: '暂无测验',
            message: '我们的题库正在建设中！',
          );
        }

        // 4. 成功
        final chapters = snapshot.data!;

        return RefreshIndicator(
          onRefresh: _onRefresh,
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: chapters.length,
            itemBuilder: (context, index) {
              final chapter = chapters[index];
              return ListTile(
                title: Text(chapter.title),
                leading: const Icon(Icons.quiz),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => QuizPage(chapter: chapter),
                    ),
                  );
                },
              );
            },
          ),
        );
      },
    );
  }
}


/// (辅助 Widget) 编程逻辑 Tab 的内容
class LogicProblemList extends StatefulWidget {
  const LogicProblemList({Key? key}) : super(key: key);
  @override
  State<LogicProblemList> createState() => _LogicProblemListState();
}

// --- ⬇️ (关键修复) 1. 混入 (with) AutomaticKeepAliveClientMixin ⬇️ ---
class _LogicProblemListState extends State<LogicProblemList> with AutomaticKeepAliveClientMixin {

  // 2. (保持存活)
  @override
  bool get wantKeepAlive => true;

  Future<List<BeginnerLogicProblemSummary>>? _problemsFuture;
  late ApiService _apiService;
  String? _token;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _apiService = Provider.of<ApiService>(context, listen: false);
    final String? currentToken = Provider.of<AuthService>(context, listen: false).token;

    if (_problemsFuture == null || _token != currentToken) {
      _token = currentToken;
      _loadData();
    }
  }

  // (加载数据)
  Future<void> _loadData() async {
    setState(() {
      _problemsFuture = _apiService.fetchLogicProblems(_token);
    });
  }

  // 4. (修改) _onRefresh 也会使用 _apiService 实例
  Future<void> _onRefresh() async {
    _problemsFuture = _apiService.fetchLogicProblems(_token); // (移除 setState)
    await _problemsFuture;
    setState(() {}); // (刷新 UI)
  }

  // (重试)
  void _retry() {
    _loadData();
  }

  // (骨架屏)
  Widget _buildLoadingShimmer() {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return Shimmer.fromColors(
      baseColor: isDarkMode ? Colors.grey[800]! : Colors.grey[300]!,
      highlightColor: isDarkMode ? Colors.grey[700]! : Colors.grey[100]!,
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        children: const [
          ListTileSkeleton(),
          ListTileSkeleton(),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // 3. (调用 super.build)
    super.build(context);

    return FutureBuilder<List<BeginnerLogicProblemSummary>>(
      future: _problemsFuture,
      builder: (context, snapshot) {

        // 1. 加载中
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildLoadingShimmer();
        }

        // 2. 失败
        if (snapshot.hasError) {
          return PlaceholderWidget(
            icon: Icons.error_outline,
            title: '加载失败',
            message: '无法连接到服务器。请检查你的网络连接。\n(${snapshot.error})',
            onRetry: _retry,
          );
        }

        // 3. 空状态
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const PlaceholderWidget(
            icon: Icons.code_off,
            title: '暂无编程题',
            message: '我们的题库正在建设中！',
          );
        }

        // 4. 成功
        final problems = snapshot.data!;

        return RefreshIndicator(
          onRefresh: _onRefresh,
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: problems.length,
            itemBuilder: (context, index) {
              final problem = problems[index];
              return ListTile(
                title: Text(problem.title),
                leading: const Icon(Icons.code),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => LogicProblemDetailPage(
                        problemSummary: problem,
                      ),
                    ),
                  );
                },
              );
            },
          ),
        );
      },
    );
  }
}