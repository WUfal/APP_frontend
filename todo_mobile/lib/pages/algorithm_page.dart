import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';

import '../models/algorithm.dart';
import '../providers/auth_service.dart';
import '../services/api_service.dart';
import 'algorithm_detail_page.dart';
import '../widgets/skeleton_loader.dart';
import '../widgets/placeholder_widget.dart';

class AlgorithmPage extends StatefulWidget {
  const AlgorithmPage({Key? key}) : super(key: key);
  @override
  State<AlgorithmPage> createState() => _AlgorithmPageState();
}

// 1. (关键新增) 混入 (with) AutomaticKeepAliveClientMixin
class _AlgorithmPageState extends State<AlgorithmPage> with AutomaticKeepAliveClientMixin {
  Future<List<AlgorithmSummary>>? _algorithmsFuture;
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

    if (_algorithmsFuture == null || _token != currentToken) {
      _token = currentToken;
      _loadData();
    }
  }

  Future<void> _loadData() async {
    setState(() {
      _algorithmsFuture = _apiService.fetchAlgorithms(_token);
    });
  }

  // 4. (修改) _onRefresh 也会使用 _apiService 实例
  Future<void> _onRefresh() async {
    _algorithmsFuture = _apiService.fetchAlgorithms(_token); // (移除 setState)
    await _algorithmsFuture;
    setState(() {}); // (刷新 UI)
  }

  void _retry() {
    _loadData();
  }

  Color _getDifficultyColor(String difficulty) {
    // ... (不变) ...
    switch (difficulty.toLowerCase()) {
      case "easy": return Colors.green;
      case "medium": return Colors.orange;
      case "hard": return Colors.red;
      default: return Colors.grey;
    }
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
          ListTileSkeleton(),
          ListTileSkeleton(),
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
        title: const Text('算法 (Algorithms)'),
      ),
      body: FutureBuilder<List<AlgorithmSummary>>(
        future: _algorithmsFuture,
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
              icon: Icons.computer_outlined,
              title: '暂无题目',
              message: '我们的题库正在建设中！',
            );
          }

          final algorithms = snapshot.data!;

          return RefreshIndicator(
            onRefresh: _onRefresh,
            child: ListView.builder(
              // physics: const AlwaysScrollableScrollPhysics(), // (RefreshIndicator 已包含)
              itemCount: algorithms.length,
              itemBuilder: (context, index) {
                // (内部的 ListTile 逻辑 100% 不变)
                final algo = algorithms[index];
                return ListTile(
                  title: Text(algo.title, style: const TextStyle(fontWeight: FontWeight.w500)),
                  subtitle: Text(
                    algo.difficulty,
                    style: TextStyle(color: _getDifficultyColor(algo.difficulty)),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => AlgorithmDetailPage(summary: algo),
                      ),
                    );
                  },
                );
              },
            ),
          );
        },
      ),
    );
  }
}