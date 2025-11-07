import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';

import '../models/course_module.dart';
import '../providers/auth_service.dart';
import '../services/api_service.dart';
import '../widgets/code_block_widget.dart';
import '../widgets/skeleton_loader.dart';
import '../widgets/placeholder_widget.dart';
import 'ai_chat_page.dart'; // (确保导入)
import '../providers/progress_provider.dart'; // (确保导入)

class BeginnerLessonDetailPage extends StatefulWidget {
  final int lessonId;
  final String lessonTitle;

  const BeginnerLessonDetailPage({
    Key? key,
    required this.lessonId,
    required this.lessonTitle,
  }) : super(key: key);

  @override
  State<BeginnerLessonDetailPage> createState() => _BeginnerLessonDetailPageState();
}

class _BeginnerLessonDetailPageState extends State<BeginnerLessonDetailPage> {
  Future<ModuleDetail>? _detailFuture;
  late ApiService _apiService;
  String? _token;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    _apiService = Provider.of<ApiService>(context, listen: false);
    final String? currentToken = Provider.of<AuthService>(context, listen: false).token;

    if (_detailFuture == null || _token != currentToken) {
      _token = currentToken;
      _loadData();
    }
  }

  Future<void> _loadData() async {
    setState(() {
      _detailFuture = _apiService.fetchBeginnerLessonDetail(_token, widget.lessonId);
    });
  }

  void _retry() {
    _loadData();
  }

  // --- ⬇️ (这就是修复) ⬇️ ---
  // (新增) AI 聊天辅助方法
  void _openAiChat(BuildContext context, String pageContext) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return FractionallySizedBox(
          heightFactor: 0.9,
          child: AiChatPage(context: pageContext),
        );
      },
    );
  }
  // --- ⬆️ (修复结束) ⬆️ ---

  Widget _buildLoadingShimmer() {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return Shimmer.fromColors(
      baseColor: isDarkMode ? Colors.grey[800]! : Colors.grey[300]!,
      highlightColor: isDarkMode ? Colors.grey[700]! : Colors.grey[100]!,
      child: ListView(
        padding: const EdgeInsets.all(16.0),
        physics: const NeverScrollableScrollPhysics(),
        children: const [
          SkeletonLoader(height: 20, width: 250),
          SizedBox(height: 24),
          SkeletonLoader(height: 16, width: double.infinity),
          SizedBox(height: 8),
          SkeletonLoader(height: 16, width: double.infinity),
          SizedBox(height: 24),
          SkeletonLoader(height: 150, width: double.infinity),
        ],
      ),
    );
  }

  // "标记完成" 的辅助方法
  void _markAsComplete(BuildContext context, ProgressProvider provider) {
    if (!provider.isLessonCompleted(widget.lessonId)) {
      provider.markLessonAsComplete(_token, widget.lessonId);
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final progressProvider = Provider.of<ProgressProvider>(context, listen: false);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.lessonTitle),
      ),

      floatingActionButton: Stack(
        children: <Widget>[
          // (AI 助教按钮)
          Positioned(
            bottom: 0.0,
            right: 0.0,
            child: FloatingActionButton(
              child: const Icon(Icons.support_agent),
              tooltip: 'AI 助教',
              onPressed: () {
                _openAiChat(context, "viewing: beginner_lesson_${widget.lessonId}");
              },
            ),
          ),

          // "标记为完成" 按钮
          Positioned(
            bottom: 80.0, // (放在 AI 按钮的上方)
            right: 0.0,
            child: FloatingActionButton.extended(
              icon: const Icon(Icons.check),
              label: const Text('标记为完成'),
              backgroundColor: Colors.green,
              onPressed: () => _markAsComplete(context, progressProvider),
            ),
          ),
        ],
      ),

      body: FutureBuilder<ModuleDetail>(
        future: _detailFuture,
        builder: (context, snapshot) {

          if (snapshot.connectionState == ConnectionState.waiting) {
            return _buildLoadingShimmer();
          }
          if (snapshot.hasError) {
            return PlaceholderWidget(
              icon: Icons.error_outline,
              title: '加载失败',
              message: '无法加载关卡内容。\n(${snapshot.error})',
              onRetry: _retry,
            );
          }
          if (!snapshot.hasData) {
            return const PlaceholderWidget(
              icon: Icons.article_outlined,
              title: '暂无内容',
              message: '该关卡内容正在建设中...',
            );
          }

          final detail = snapshot.data!;
          final blocks = detail.blocks;

          return ListView.builder(
            // (为浮动按钮留出空间)
            padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 160.0),
            itemCount: blocks.length,
            itemBuilder: (context, index) {
              final block = blocks[index];

              switch (block.type) {
                case "text":
                  return Text(
                    block.content,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontSize: 17.0,
                      height: 1.6,
                    ),
                  );
                case "sub-header":
                  return Padding(
                    padding: const EdgeInsets.only(top: 24.0, bottom: 8.0),
                    child: Text(
                      block.content,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  );
                case "code":
                  return CodeBlockWidget(
                    codeContent: block.content,
                    language: block.language ?? 'java',
                    isBeginner: true, // (A 路径，显示"运行")
                  );
                default:
                  return Text("未知内容块: ${block.content}");
              }
            },
          );
        },
      ),
    );
  }
}