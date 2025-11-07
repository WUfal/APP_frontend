import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';

import '../models/beginner_level.dart';
import '../providers/auth_service.dart';
import '../services/api_service.dart';
import 'beginner_lesson_detail_page.dart';
import '../widgets/skeleton_loader.dart';
import '../widgets/placeholder_widget.dart';
import '../providers/progress_provider.dart'; // <--- 1. (新增) 导入 ProgressProvider

class BeginnerLearnPage extends StatefulWidget {
  const BeginnerLearnPage({Key? key}) : super(key: key);
  @override
  State<BeginnerLearnPage> createState() => _BeginnerLearnPageState();
}

class _BeginnerLearnPageState extends State<BeginnerLearnPage> with AutomaticKeepAliveClientMixin {
  Future<List<BeginnerLevelDto>>? _levelsFuture;
  late ApiService _apiService;
  String? _token;

  @override
  bool get wantKeepAlive => true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    _apiService = Provider.of<ApiService>(context, listen: false);
    final String? currentToken = Provider.of<AuthService>(context, listen: false).token;

    if (_levelsFuture == null || _token != currentToken) {
      _token = currentToken;
      _loadData();
    }
  }

  Future<void> _loadData() async {
    setState(() {
      _levelsFuture = _apiService.fetchBeginnerLevels(_token);
    });
  }

  // 4. (修改) _onRefresh 也会使用 _apiService 实例
  Future<void> _onRefresh() async {
    // (刷新时，不仅要加载课程，还要加载进度)
    final progressProvider = Provider.of<ProgressProvider>(context, listen: false);

    // (并行加载)
    setState(() {
      _levelsFuture = _apiService.fetchBeginnerLevels(_token);
      progressProvider.loadProgress(_token); // <--- (同时刷新进度)
    });

    await _levelsFuture;
  }

  void _retry() {
    _loadData();
  }

  Widget _buildLoadingShimmer() {
    // ... (不变) ...
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return Shimmer.fromColors(
      baseColor: isDarkMode ? Colors.grey[800]! : Colors.grey[300]!,
      highlightColor: isDarkMode ? Colors.grey[700]! : Colors.grey[100]!,
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        children: const [
          ExpansionTileSkeleton(),
          Divider(height: 1, thickness: 1, indent: 16, endIndent: 16),
          ExpansionTileSkeleton(),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    // 2. (关键新增) 在 build 方法中监听 ProgressProvider
    //    (我们需要它来动态更新“对勾”)
    final progressProvider = Provider.of<ProgressProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('基础训练营 (A路径)'),
      ),
      body: FutureBuilder<List<BeginnerLevelDto>>(
        future: _levelsFuture,
        builder: (context, snapshot) {

          if (snapshot.connectionState == ConnectionState.waiting || progressProvider.isLoading) {
            return _buildLoadingShimmer();
          }
          if (snapshot.hasError) {
            return PlaceholderWidget(
              icon: Icons.error_outline,
              title: '加载失败',
              message: '无法连接到服务器。请检查你的网络连接。\n(${snapshot.error})',
              onRetry: _retry,
            );
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const PlaceholderWidget(
              icon: Icons.school_outlined,
              title: '暂无课程',
              message: '我们正在努力准备课程，请稍后再来查看！',
            );
          }

          final levels = snapshot.data!;

          return RefreshIndicator(
            onRefresh: _onRefresh,
            child: ListView.builder(
              itemCount: levels.length,
              itemBuilder: (context, index) {
                final level = levels[index];
                return ExpansionTile(
                  initiallyExpanded: index == 0,
                  title: Text(
                    level.title,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  // 3. (修改) 展开后的“小关卡”
                  children: level.lessons.map((lesson) {

                    // 4. (关键) 检查该关卡是否已完成
                    final bool isCompleted = progressProvider.isLessonCompleted(lesson.id);

                    return ListTile(
                      title: Text(lesson.title),
                      // 5. (关键) 动态图标
                      leading: Icon(
                        isCompleted ? Icons.check_circle : Icons.circle_outlined,
                        size: 20,
                        color: isCompleted ? Colors.green : Colors.grey,
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => BeginnerLessonDetailPage(
                              lessonId: lesson.id,
                              lessonTitle: lesson.title,
                            ),
                          ),
                        );
                      },
                    );
                  }).toList(),
                );
              },
            ),
          );
        },
      ),
    );
  }
}