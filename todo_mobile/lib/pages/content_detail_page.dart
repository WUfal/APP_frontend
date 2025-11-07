import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart'; // <--- 1. (新增) 导入 Shimmer
import 'ai_chat_page.dart';
import '../models/course_module.dart';
import '../providers/auth_service.dart';
import '../services/api_service.dart';
import '../widgets/code_block_widget.dart';
import '../providers/bookmark_provider.dart';
import '../widgets/skeleton_loader.dart'; // <--- 2. (新增) 导入骨架
import '../widgets/placeholder_widget.dart'; // <--- 3. (新增) 导入占位符

class ContentDetailPage extends StatefulWidget {
  final String moduleId;
  final String moduleTitle;

  const ContentDetailPage({
    Key? key,
    required this.moduleId,
    required this.moduleTitle,
  }) : super(key: key);

  @override
  State<ContentDetailPage> createState() => _ContentDetailPageState();
}

class _ContentDetailPageState extends State<ContentDetailPage> {
  Future<ModuleDetail>? _detailFuture;

  late ApiService _apiService;
  String? _token; // (用于跟踪 token 变化)

  void _openAiChat(BuildContext context, String pageContext) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return FractionallySizedBox(
          heightFactor: 0.9,
          // 3. (关键修改) 传递上下文
          child: AiChatPage(context: pageContext),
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
    if (_detailFuture == null || _token != currentToken) {
      _token = currentToken;
      _loadData();
    }
  }

  // 4. (新增) 将“加载数据”提取为一个独立方法
  Future<void> _loadData() async {
    setState(() {
      _detailFuture = _apiService.fetchModuleDetail(_token, widget.moduleId);
    });
  }

  // 5. (新增) “重试”的逻辑
  void _retry() {
    _loadData();
  }

  // 6. (新增) 构建 Shimmer 加载动画
  Widget _buildLoadingShimmer() {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return Shimmer.fromColors(
      baseColor: isDarkMode ? Colors.grey[800]! : Colors.grey[300]!,
      highlightColor: isDarkMode ? Colors.grey[700]! : Colors.grey[100]!,
      child: ListView(
        padding: const EdgeInsets.all(16.0),
        physics: const NeverScrollableScrollPhysics(),
        children: const [
          // (模仿“文本-代码-文本”的布局)
          SkeletonLoader(height: 20, width: 250), // 子标题
          SizedBox(height: 24),
          SkeletonLoader(height: 16, width: double.infinity), // 文本
          SizedBox(height: 8),
          SkeletonLoader(height: 16, width: double.infinity), // 文本
          SizedBox(height: 24),
          SkeletonLoader(height: 150, width: double.infinity), // 代码块
          SizedBox(height: 24),
          SkeletonLoader(height: 16, width: double.infinity), // 文本
        ],
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    const String bookmarkType = "COURSE_MODULE";

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.moduleTitle),
        actions: [
          // (收藏按钮 - 保持不变)
          Consumer<BookmarkProvider>(
            builder: (context, bookmarkProvider, child) {
              final bool isMarked = bookmarkProvider.isBookmarked(
                  bookmarkType,
                  widget.moduleId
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
                        widget.moduleId
                    );
                  } else {
                    bookmarkProvider.addBookmark(
                        token,
                        bookmarkType,
                        widget.moduleId,
                        widget.moduleTitle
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
          // (传递 B 路径的上下文)
          _openAiChat(context, "viewing: ${widget.moduleId}");
        },
      ),
      body: FutureBuilder<ModuleDetail>(
        future: _detailFuture,
        builder: (context, snapshot) {

          // 7. (关键修改) 替换所有状态
          if (snapshot.connectionState == ConnectionState.waiting) {
            return _buildLoadingShimmer(); // <--- (新)
          }
          if (snapshot.hasError) {
            return PlaceholderWidget( // <--- (新)
              icon: Icons.error_outline,
              title: '加载失败',
              message: '无法加载课程内容。\n(${snapshot.error})',
              onRetry: _retry,
            );
          }
          if (!snapshot.hasData) {
            return const PlaceholderWidget( // <--- (新)
              icon: Icons.article_outlined,
              title: '暂无内容',
              message: '该课程内容正在建设中...',
            );
          }
          // --- (修改结束) ---

          // (加载成功后的 ListView 逻辑 100% 不变)
          final detail = snapshot.data!;
          final blocks = detail.blocks;

          return ListView.builder(
            padding: const EdgeInsets.all(16.0),
            itemCount: blocks.length,
            itemBuilder: (context, index) {
              // ... (switch(block.type) 逻辑不变) ...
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
                    isBeginner: false, // (B 路径)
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