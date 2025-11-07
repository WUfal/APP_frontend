import 'package:flutter/material.dart';
import 'package:highlight/languages/java.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';

// 1. (导入代码编辑器 和 语言)
import 'package:code_text_field/code_text_field.dart';

import 'package:flutter_highlight/themes/monokai-sublime.dart';
import 'package:flutter_highlight/themes/github.dart';
// 2. (导入服务和模型)
import '../models/beginner_logic_problem.dart';
import '../models/course_module.dart';
import '../providers/auth_service.dart';
import '../services/api_service.dart';
import '../widgets/code_block_widget.dart';
import '../widgets/skeleton_loader.dart';
import '../widgets/placeholder_widget.dart';
import 'ai_chat_page.dart';
class LogicProblemDetailPage extends StatefulWidget {
  final BeginnerLogicProblemSummary problemSummary;

  const LogicProblemDetailPage({Key? key, required this.problemSummary})
      : super(key: key);

  @override
  State<LogicProblemDetailPage> createState() => _LogicProblemDetailPageState();
}

class _LogicProblemDetailPageState extends State<LogicProblemDetailPage> {
  Future<BeginnerLogicProblemDetail>? _problemDetailFuture;

  // (关键) 声明 ApiService，但 *不* 在这里初始化
  late ApiService _apiService;

  CodeController? _codeController;
  String? _token;

  bool _isRunLoading = false;
  String _output = "";
  String _error = "";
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

    // (关键) 从 Provider 获取 *共享* 的实例
    _apiService = Provider.of<ApiService>(context, listen: false);

    final String? currentToken = Provider.of<AuthService>(context, listen: false).token;

    if (_problemDetailFuture == null || _token != currentToken) {
      _token = currentToken;
      _loadData();
    }
  }

  // (加载数据)
  Future<void> _loadData() async {
    setState(() {
      _codeController = null;
      _problemDetailFuture = _apiService.fetchLogicProblemDetail(_token, widget.problemSummary.id);

      _problemDetailFuture!.then((detail) {
        setState(() {
          _codeController = CodeController(
            text: detail.codeStub,
            language:java, // <-- 现在 'java' 已被正确导入
            // 3. (已修改) 'theme' 参数不属于 Controller，已将其移除
          );
        });
      }).catchError((_) {
        // (如果加载失败，也需要处理)
        // (FutureBuilder 会捕获这个错误并显示 PlaceholderWidget)
      });
    });
  }

  // (重试)
  void _retry() {
    _loadData();
  }

  // (运行代码)
  Future<void> _runCode() async {
    if (_codeController == null) return;

    setState(() {
      _isRunLoading = true;
      _output = "";
      _error = "";
    });

    try {
      // (Token 已在 didChangeDependencies 中获取)
      final response = await _apiService.runCode(_token, _codeController!.text);

      setState(() {
        _output = response['output'] ?? "";
        _error = response['error'] ?? "";
      });

    } catch (e) {
      setState(() { _error = "连接沙盒失败: $e"; });
    } finally {
      setState(() { _isRunLoading = false; });
    }
  }

  // (骨架屏)
  Widget _buildLoadingShimmer() {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return Shimmer.fromColors(
      baseColor: isDarkMode ? Colors.grey[800]! : Colors.grey[300]!,
      highlightColor: isDarkMode ? Colors.grey[700]! : Colors.grey[100]!,
      child: Column(
        children: [
          Container(
            height: kTextTabBarHeight,
            width: double.infinity,
            color: isDarkMode ? Colors.grey[800]! : Colors.white,
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: const [
                  Expanded(
                    flex: 3,
                    child: SkeletonLoader(width: double.infinity),
                  ),
                  SizedBox(height: 16),
                  SkeletonLoader(height: 50, width: double.infinity),
                  SizedBox(height: 16),
                  Expanded(
                    flex: 2,
                    child: SkeletonLoader(width: double.infinity),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _codeController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.problemSummary.title),
          bottom: const TabBar(
            tabs: [
              Tab(text: '题目描述'),
              Tab(text: '代码编辑器'),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton(
          child: const Icon(Icons.support_agent),
          tooltip: 'AI 助教',
          onPressed: () {
            // (传递 A 路径编程的上下文)
            _openAiChat(context, "viewing: beginner_logic_${widget.problemSummary.id}");
          },
        ),
        body: FutureBuilder<BeginnerLogicProblemDetail>(
          future: _problemDetailFuture,
          builder: (context, snapshot) {

            // (加载中)
            if (snapshot.connectionState == ConnectionState.waiting || _codeController == null) {
              return _buildLoadingShimmer();
            }

            // (失败)
            if (snapshot.hasError) {
              return PlaceholderWidget(
                icon: Icons.error_outline,
                title: '加载失败',
                message: '无法加载题目内容。\n(${snapshot.error})',
                onRetry: _retry,
              );
            }

            // (空)
            if (!snapshot.hasData) {
              return const PlaceholderWidget(
                icon: Icons.article_outlined,
                title: '暂无内容',
                message: '该题目内容正在建设中...',
              );
            }

            // (成功)
            final detail = snapshot.data!;

            return TabBarView(
              children: [
                _buildDescriptionTab(detail.descriptionBlocks),
                _buildEditorTab(context),
              ],
            );
          },
        ),
      ),
    );
  }

  // (辅助) 构建“题目描述”Tab
  Widget _buildDescriptionTab(List<ContentBlock> blocks) {
    return ListView.builder(
      padding: const EdgeInsets.all(16.0),
      itemCount: blocks.length,
      itemBuilder: (context, index) {
        final block = blocks[index];
        switch (block.type) {
          case "text":
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Text(block.content, style: const TextStyle(fontSize: 16.0, height: 1.5)),
            );
          case "sub-header":
            return Padding(
              padding: const EdgeInsets.only(top: 16.0, bottom: 8.0),
              child: Text(block.content, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            );
          case "code":
            return CodeBlockWidget(
              codeContent: block.content,
              language: block.language ?? 'java',
              isBeginner: false, // (描述块不需要“运行”)
            );
          default:
            return Text("未知内容块: ${block.content}");
        }
      },
    );
  }

  // (辅助) 构建“代码编辑器”Tab
  Widget _buildEditorTab(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Column(
      children: [
        // 1. 编辑器
        Expanded(
          flex: 3,
          child: SingleChildScrollView(
            child: CodeField(
              controller: _codeController!,
              textStyle: const TextStyle(fontFamily: 'monospace'),
            ),
          ),
        ),

        // 2. 运行按钮
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: _isRunLoading
              ? const Center(child: CircularProgressIndicator())
              : FilledButton.icon(
            icon: const Icon(Icons.play_arrow),
            label: const Text('运 行 代 码'),
            style: FilledButton.styleFrom(
              minimumSize: const Size(double.infinity, 50),
              backgroundColor: Colors.green,
            ),
            onPressed: _runCode,
          ),
        ),

        // 3. 输出/错误 面板
        Expanded(
          flex: 2,
          child: Container(
            width: double.infinity,
            color: isDarkMode
                ? Colors.black54
                : Colors.grey.shade200,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _error.isNotEmpty ? "错误" : "输出",
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: _error.isNotEmpty ? Colors.red : Colors.green,
                  ),
                ),
                const Divider(),
                Expanded(
                  child: SingleChildScrollView(
                    child: Text(
                      _error.isNotEmpty ? _error : _output,
                      style: const TextStyle(fontFamily: 'monospace', fontSize: 14),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}