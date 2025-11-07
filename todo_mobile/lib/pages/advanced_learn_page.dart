import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';

import '../models/course_module.dart';
import '../providers/auth_service.dart';
import '../services/api_service.dart';
import 'content_detail_page.dart';
import '../widgets/skeleton_loader.dart';
import '../widgets/placeholder_widget.dart';

class AdvancedLearnPage extends StatefulWidget {
  const AdvancedLearnPage({Key? key}) : super(key: key);
  @override
  State<AdvancedLearnPage> createState() => _AdvancedLearnPageState();
}

// 1. (关键新增) 混入 (with) AutomaticKeepAliveClientMixin
class _AdvancedLearnPageState extends State<AdvancedLearnPage> with AutomaticKeepAliveClientMixin {
  Future<List<ModuleGroup>>? _modulesFuture;
  late ApiService _apiService;
  String? _token;

  // 2. (关键新增) 告诉 mixin 我们要保持存活
  @override
  bool get wantKeepAlive => true; // <--- (设置为 true)

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _apiService = Provider.of<ApiService>(context, listen: false);
    final String? currentToken = Provider.of<AuthService>(context, listen: false).token;
    if (_modulesFuture == null || _token != currentToken) {
      _token = currentToken;
      _loadData();
    }
  }

  Future<void> _loadData() async {
    setState(() {
      _modulesFuture = _apiService.fetchAdvancedModules(_token);
    });
  }

  Future<void> _onRefresh() async {
    _modulesFuture = _apiService.fetchAdvancedModules(_token); // (移除 setState)
    await _modulesFuture;
    setState(() {}); // (刷新 UI)
  }

  // (修改 _retry)
  void _retry() {
    _loadData(); // (调用 _loadData，它内部有 setState)
  }

  Widget _buildLoadingShimmer() {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Shimmer.fromColors(
      baseColor: isDarkMode ? Colors.grey[800]! : Colors.grey[300]!,
      highlightColor: isDarkMode ? Colors.grey[700]! : Colors.grey[100]!,
      child: ListView(
        physics: const NeverScrollableScrollPhysics(), // 加载时禁止滚动
        children: const [
          // (模仿我们的分组列表 UI)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
            child: SkeletonLoader(height: 24, width: 120), // 组标题
          ),
          ListTileSkeleton(), // 第1项
          ListTileSkeleton(), // 第2项
          ListTileSkeleton(), // 第3项
          Divider(height: 1, thickness: 1, indent: 16, endIndent: 16),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
            child: SkeletonLoader(height: 24, width: 120), // 组标题
          ),
          ListTileSkeleton(),
          ListTileSkeleton(),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // 3. (关键新增) 必须调用 super.build()
    super.build(context); // <--- (Mixin 要求)

    return Scaffold(
      appBar: AppBar(
        title: const Text("进阶学习 (B路径)"),
      ),
      body: FutureBuilder<List<ModuleGroup>>(
        future: _modulesFuture,
        builder: (context, snapshot) {

          if (snapshot.connectionState == ConnectionState.waiting) {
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

          final List<ModuleGroup> moduleGroups = snapshot.data!;

          return RefreshIndicator(
            onRefresh: _onRefresh,
            child: ListView.builder(
              // (Mixin 依赖 PrimaryScrollController，
              //  我们不需要 AlwaysScrollableScrollPhysics() 了)
              // physics: const AlwaysScrollableScrollPhysics(), // (可以移除)
              itemCount: moduleGroups.length,
              itemBuilder: (context, groupIndex) {
                final group = moduleGroups[groupIndex];
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                      child: Text(
                        group.groupTitle,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Column(
                      children: group.items.map((item) {
                        return ListTile(
                          title: Text(item.title),
                          subtitle: Text(item.description),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => ContentDetailPage(
                                  moduleId: item.id,
                                  moduleTitle: item.title,
                                ),
                              ),
                            );
                          },
                        );
                      }).toList(),
                    ),
                    if (groupIndex < moduleGroups.length - 1)
                      const Divider(height: 1, thickness: 1, indent: 16, endIndent: 16),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }
}