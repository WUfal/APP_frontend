import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart'; // <--- 1. (新增) 导入 Shimmer
import 'ai_chat_page.dart';
import '../models/project.dart';
import '../providers/auth_service.dart';
import '../services/api_service.dart';
import '../widgets/code_block_widget.dart';
import '../providers/bookmark_provider.dart';
import '../widgets/skeleton_loader.dart'; // <--- 2. (新增) 导入骨架
import '../widgets/placeholder_widget.dart'; // <--- 3. (新增) 导入占位符

class ProjectDetailPage extends StatefulWidget {
  final ProjectSummary projectSummary;
  const ProjectDetailPage({Key? key, required this.projectSummary}) : super(key: key);

  @override
  State<ProjectDetailPage> createState() => _ProjectDetailPageState();
}

class _ProjectDetailPageState extends State<ProjectDetailPage> {
  Future<ProjectDetail>? _projectDetailFuture;
  late ApiService _apiService;

  String? _token; // (用于跟踪 token 变化)

  void _openAiChat(BuildContext context, String pageContext) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return FractionallySizedBox(
          heightFactor: 0.9,
          child: AiChatPage(context: pageContext), // (传递上下文)
        );
      },
    );
  }
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _apiService = Provider.of<ApiService>(context, listen: false);
    final String? currentToken = Provider.of<AuthService>(context, listen: false).token;

    // (只在 token 变化 或 首次加载时 获取数据)
    if (_projectDetailFuture == null || _token != currentToken) {
      _token = currentToken;
      _loadData();
    }
  }

  // 4. (新增) 将“加载数据”提取为一个独立方法
  Future<void> _loadData() async {
    setState(() {
      _projectDetailFuture = _apiService.fetchProjectDetail(_token, widget.projectSummary.id);
    });
  }

  // 5. (新增) “重试”的逻辑
  void _retry() {
    _loadData();
  }

  // 6. (新增) 构建 Shimmer 加载动画 (复用 ExpansionTileSkeleton)
  Widget _buildLoadingShimmer() {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return Shimmer.fromColors(
      baseColor: isDarkMode ? Colors.grey[800]! : Colors.grey[300]!,
      highlightColor: isDarkMode ? Colors.grey[700]! : Colors.grey[100]!,
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        children: const [
          ExpansionTileSkeleton(), // <--- (复用)
          Divider(height: 1, thickness: 1, indent: 16, endIndent: 16),
          ExpansionTileSkeleton(), // <--- (复用)
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const String bookmarkType = "PROJECT";

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.projectSummary.title),
        actions: [
          // (收藏按钮 - 保持不变)
          Consumer<BookmarkProvider>(
            builder: (context, bookmarkProvider, child) {
              final bool isMarked = bookmarkProvider.isBookmarked(
                  bookmarkType,
                  widget.projectSummary.id
              );

              return IconButton(
                icon: Icon(
                  isMarked ? Icons.bookmark : Icons.bookmark_border_outlined,
                ),
                tooltip: isMarked ? '取消收藏' : '收藏',
                onPressed: () {
                  final String? token = Provider.of<AuthService>(context, listen: false).token;
                  if (isMarked) {
                    bookmarkProvider.removeBookmark(
                        token,
                        bookmarkType,
                        widget.projectSummary.id
                    );
                  } else {
                    bookmarkProvider.addBookmark(
                        token,
                        bookmarkType,
                        widget.projectSummary.id,
                        widget.projectSummary.title
                    );
                  }
                },
              );
            },
          )
        ],
      ),
      floatingActionButton: FloatingActionButton(
        child: const Icon(Icons.support_agent),
        tooltip: 'AI 助教',
        onPressed: () {
          // (传递 B 路径项目的上下文)
          _openAiChat(context, "viewing: ${widget.projectSummary.id}");
        },
      ),
      body: FutureBuilder<ProjectDetail>(
        future: _projectDetailFuture,
        builder: (context, snapshot) {

          // 7. (关键修改) 替换所有状态
          if (snapshot.connectionState == ConnectionState.waiting) {
            return _buildLoadingShimmer(); // <--- (新)
          }
          if (snapshot.hasError) {
            return PlaceholderWidget( // <--- (新)
              icon: Icons.error_outline,
              title: '加载失败',
              message: '无法加载项目内容。\n(${snapshot.error})',
              onRetry: _retry,
            );
          }
          if (!snapshot.hasData || snapshot.data!.steps.isEmpty) {
            return const PlaceholderWidget( // <--- (新)
              icon: Icons.article_outlined,
              title: '暂无内容',
              message: '该项目内容正在建设中...',
            );
          }
          // --- (修改结束) ---

          // (加载成功后的 ListView 逻辑 100% 不变)
          final projectDetail = snapshot.data!;

          return ListView.builder(
            itemCount: projectDetail.steps.length,
            itemBuilder: (context, index) {
              // ... (ExpansionTile 逻辑不变) ...
              final step = projectDetail.steps[index];
              return ExpansionTile(
                initiallyExpanded: index == 0,
                title: Text(
                  step.stepTitle,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: step.blocks.map((block) {
                        // ... (switch(block.type) 逻辑不变) ...
                        switch (block.type) {
                          case "text":
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8.0),
                              child: Text(
                                block.content,
                                style: const TextStyle(fontSize: 16.0, height: 1.5),
                              ),
                            );
                          case "code":
                            return CodeBlockWidget(
                              codeContent: block.content,
                              language: block.language ?? 'java',
                            );
                          case "sub-header":
                            return Padding(
                              padding: const EdgeInsets.only(top: 16.0, bottom: 8.0),
                              child: Text(
                                block.content,
                                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                              ),
                            );
                          default:
                            return Text("未知内容块: ${block.content}");
                        }
                      }).toList(),
                    ),
                  )
                ],
              );
            },
          );
        },
      ),
    );
  }
}