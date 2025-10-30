import 'package:flutter/material.dart';
import '../models/course_module.dart';
import '../services/api_service.dart';
import '../widgets/code_block_widget.dart'; // 导入我们刚写的代码块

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
  late Future<ModuleDetail> _detailFuture;
  final ApiService apiService = ApiService();

  @override
  void initState() {
    super.initState();
    _detailFuture = apiService.fetchModuleDetail(widget.moduleId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.moduleTitle), // 标题栏显示传过来的标题
      ),
      body: FutureBuilder<ModuleDetail>(
        future: _detailFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text("加载失败: ${snapshot.error}"));
          }
          if (!snapshot.hasData) {
            return const Center(child: Text("没有内容"));
          }

          final detail = snapshot.data!;
          final blocks = detail.blocks;

          // 使用 ListView 来渲染内容块
          return ListView.builder(
            padding: const EdgeInsets.all(16.0),
            itemCount: blocks.length,
            itemBuilder: (context, index) {
              final block = blocks[index];

              // 根据 'type' 渲染不同的 Widget
              switch (block.type) {
                case "text":
                  return Text(
                    block.content,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontSize: 17.0,
                      height: 1.6, // 1.6倍行高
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