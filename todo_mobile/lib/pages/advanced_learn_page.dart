import 'package:flutter/material.dart';
import '../models/course_module.dart';
import '../services/api_service.dart';
import 'content_detail_page.dart';
// 这是B路径(进阶)的 "学习" Tab主页
class AdvancedLearnPage extends StatefulWidget {
  const AdvancedLearnPage({Key? key}) : super(key: key);

  @override
  State<AdvancedLearnPage> createState() => _AdvancedLearnPageState();
}

class _AdvancedLearnPageState extends State<AdvancedLearnPage> {
  // 使用 Future 来保存API的请求状态
  late Future<List<ModuleGroup>> _modulesFuture;
  final ApiService apiService = ApiService();

  @override
  void initState() {
    super.initState();
    // 页面加载时，自动发起API请求
    _modulesFuture = apiService.fetchAdvancedModules();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("进阶学习 (B路径)"),
        // TODO: 在这里放搜索框
      ),
      body: FutureBuilder<List<ModuleGroup>>(
        future: _modulesFuture,
        builder: (context, snapshot) {
          // 1. 加载中
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // 2. 加载失败
          if (snapshot.hasError) {
            return Center(child: Text("加载失败: ${snapshot.error}"));
          }

          // 3. 加载成功 (但没数据)
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text("没有课程内容"));
          }

          // 4. 加载成功 (有数据) -> 渲染分组列表
          final List<ModuleGroup> moduleGroups = snapshot.data!;

          // 我们使用 ListView.builder 来渲染，性能更好
          return ListView.builder(
            itemCount: moduleGroups.length, // 有多少个分组
            itemBuilder: (context, groupIndex) {
              final group = moduleGroups[groupIndex];

              // 使用Column来组合 "组标题" + "子项列表"
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // --- 组标题 ---
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                    child: Text(
                      group.groupTitle,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  // --- 子项列表 ---
                  // 使用 Column + map 来渲染子项，因为子项不多
                  // 如果子项非常多，这里应该用一个嵌套的ListView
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
                          // TODO: 点击后，导航到内容详情页
                          print("Tapped on ${item.id}");
                        },
                      );
                    }).toList(),
                  ),

                  // 分隔符
                  if (groupIndex < moduleGroups.length - 1)
                    const Divider(height: 1, thickness: 1, indent: 16, endIndent: 16),
                ],
              );
            },
          );
        },
      ),
    );
  }
}