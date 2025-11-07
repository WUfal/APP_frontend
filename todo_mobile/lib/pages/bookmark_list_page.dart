import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

// 1. (导入我们的服务和模型)
import '../providers/auth_service.dart';
import '../providers/bookmark_provider.dart';
import '../widgets/placeholder_widget.dart';
import '../models/bookmark.dart'; // <--- (这是修复)

// 2. (导入所有需要跳转的详情页)
import 'content_detail_page.dart';
import 'project_detail_page.dart';
import 'algorithm_detail_page.dart';

// 3. (导入详情页需要的“摘要”模型)
import '../models/project.dart';
import '../models/algorithm.dart';

class BookmarkListPage extends StatelessWidget {
  const BookmarkListPage({Key? key}) : super(key: key);

  // (辅助方法：根据类型返回图标)
  IconData _getIconForType(String type) {
    switch (type) {
      case "COURSE_MODULE":
        return Icons.school;
      case "PROJECT":
        return Icons.code;
      case "ALGORITHM":
        return Icons.computer;
      default:
        return Icons.bookmark;
    }
  }

  // (辅助方法：导航到详情页)
  void _navigateToDetail(BuildContext context, Bookmark bookmark) {
    switch (bookmark.type) {

      case "COURSE_MODULE":
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ContentDetailPage(
              moduleId: bookmark.bookmarkedId,
              moduleTitle: bookmark.title,
            ),
          ),
        );
        break;

      case "PROJECT":
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ProjectDetailPage(
              projectSummary: ProjectSummary(
                id: bookmark.bookmarkedId,
                title: bookmark.title,
                description: '', // (收藏列表里没有存这个)
                techStack: '',   // (收藏列表里没有存这个)
              ),
            ),
          ),
        );
        break;

      case "ALGORITHM":
        Navigator.push(
          context,
          MaterialPageRoute(
            // ✅ 修复: 必须指向 AlgorithmDetailPage
            builder: (context) => AlgorithmDetailPage(
              // ✅ 修复: 必须创建 AlgorithmSummary
              summary: AlgorithmSummary(
                id: bookmark.bookmarkedId,
                title: bookmark.title,
                difficulty: '', // (我们没有存这个, 留空)
              ),
            ),
          ),
        );
        break;

      default:
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('无法识别的收藏类型: ${bookmark.type}')),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('我的收藏'),
      ),
      body: Consumer<BookmarkProvider>(
        builder: (context, bookmarkProvider, child) {

          // (处理状态) 加载中
          if (bookmarkProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          // (处理状态) 加载失败
          if (bookmarkProvider.error != null) {
            return PlaceholderWidget(
              icon: Icons.error_outline,
              title: '加载收藏失败',
              message: bookmarkProvider.error.toString(),
              onRetry: () {
                final String? token = Provider.of<AuthService>(context, listen: false).token;
                bookmarkProvider.loadBookmarks(token);
              },
            );
          }

          // (处理状态) 空状态
          if (bookmarkProvider.bookmarks.isEmpty) {
            return const PlaceholderWidget(
              icon: Icons.bookmark_border,
              title: '暂无收藏',
              message: '你可以在课程、项目或算法详情页找到收藏按钮。',
            );
          }

          // (处理状态) 成功
          final bookmarks = bookmarkProvider.bookmarks;

          return ListView.builder(
            itemCount: bookmarks.length,
            itemBuilder: (context, index) {
              final bookmark = bookmarks[index];
              return ListTile(
                leading: Icon(_getIconForType(bookmark.type)),
                title: Text(bookmark.title),
                subtitle: Text(bookmark.type), // (显示类型)
                trailing: IconButton(
                  icon: const Icon(Icons.bookmark_remove),
                  tooltip: '取消收藏',
                  onPressed: () {
                    // (调用 Provider 的 remove 方法)
                    final String? token = Provider.of<AuthService>(context, listen: false).token;
                    bookmarkProvider.removeBookmark(
                        token,
                        bookmark.type,
                        bookmark.bookmarkedId
                    );
                  },
                ),
                onTap: () {
                  _navigateToDetail(context, bookmark); // (调用新方法)
                },
              );
            },
          );
        },
      ),
    );
  }
}