import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';

import '../models/project.dart';
import '../providers/auth_service.dart';
import '../services/api_service.dart';
import 'project_detail_page.dart';
import '../widgets/skeleton_loader.dart';
import '../widgets/placeholder_widget.dart';

class ProjectPage extends StatefulWidget {
  const ProjectPage({Key? key}) : super(key: key);

  @override
  State<ProjectPage> createState() => _ProjectPageState();
}

// 1. (关键新增) 混入 (with) AutomaticKeepAliveClientMixin
class _ProjectPageState extends State<ProjectPage> with AutomaticKeepAliveClientMixin {
  Future<List<ProjectSummary>>? _projectsFuture;
  late ApiService _apiService;
  String? _token;

  // 2. (关键新增) 告诉 mixin 我们要保持存活
  @override
  bool get wantKeepAlive => true; // <--- (设置为 true)

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final String? currentToken = Provider.of<AuthService>(context, listen: false).token;

    // (只在 token 变化 或 首次加载时 获取数据)
    if (_projectsFuture == null || _token != currentToken) {
      _token = currentToken;
      _loadData();
    }
  }

  // 3. (修改) 将“加载数据”提取为一个独立方法 (原 _retry)
  Future<void> _loadData() async {
    setState(() {
      _projectsFuture = _apiService.fetchProjects(_token);
    });
  }

  // 4. (修改) _onRefresh 也会使用 _apiService 实例
  Future<void> _onRefresh() async {
    _projectsFuture = _apiService.fetchProjects(_token); // (移除 setState)
    await _projectsFuture;
    setState(() {}); // (刷新 UI)
  }

  void _retry() {
    _loadData();
  }

  // (骨架屏 Shimmer 辅助方法 - 不变)
  Widget _buildLoadingShimmer() {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return Shimmer.fromColors(
      baseColor: isDarkMode ? Colors.grey[800]! : Colors.grey[300]!,
      highlightColor: isDarkMode ? Colors.grey[700]! : Colors.grey[100]!,
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(8.0),
        children: const [
          ProjectCardSkeleton(),
          ProjectCardSkeleton(),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // 5. (关键新增) 必须调用 super.build()
    super.build(context); // <--- (Mixin 要求)

    return Scaffold(
      appBar: AppBar(
        title: const Text('项目 (Projects)'),
      ),
      body: FutureBuilder<List<ProjectSummary>>(
        future: _projectsFuture,
        builder: (context, snapshot) {

          if (snapshot.connectionState == ConnectionState.waiting) {
            return _buildLoadingShimmer();
          }

          if (snapshot.hasError) {
            return PlaceholderWidget(
              icon: Icons.error_outline,
              title: '加载失败',
              message: '无法连接到服务器。请检查你的网络连接。\n(${snapshot.error})',
              onRetry: _loadData, // (使用 _loadData 作为 retry)
            );
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const PlaceholderWidget(
              icon: Icons.code_off,
              title: '暂无项目',
              message: '我们正在努力开发新项目，请稍后再来！',
            );
          }

          final projects = snapshot.data!;

          return RefreshIndicator(
            onRefresh: _onRefresh,
            child: ListView.builder(
              // (physics: AlwaysScrollableScrollPhysics() 已被 RefreshIndicator 隐式包含)
              padding: const EdgeInsets.all(8.0),
              itemCount: projects.length,
              itemBuilder: (context, index) {
                // (内部的 Card, ListTile, Chip 逻辑 100% 不变)
                final project = projects[index];
                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 8.0),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16.0),
                    title: Text(
                      project.title,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(project.description),
                          const SizedBox(height: 8),
                          Chip(
                            label: Text(project.techStack),
                            backgroundColor: Colors.blue.shade50,
                            labelStyle: TextStyle(color: Colors.blue.shade800),
                          ),
                        ],
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ProjectDetailPage(projectSummary: project),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}