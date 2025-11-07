import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';
import '../providers/auth_service.dart';
import 'bookmark_list_page.dart'; // (导入收藏页)

// 1. (修改) 变为 StatefulWidget
class ProfilePage extends StatefulWidget {
  final bool isBeginner;

  const ProfilePage({Key? key, this.isBeginner = false}) : super(key: key);

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

// 2. (关键新增) 混入 (with) AutomaticKeepAliveClientMixin
class _ProfilePageState extends State<ProfilePage> with AutomaticKeepAliveClientMixin {

  // 3. (关键新增) 告诉 mixin 我们要保持存活
  @override
  bool get wantKeepAlive => true; // <--- (设置为 true)

  @override
  Widget build(BuildContext context) {
    // 4. (关键新增) 必须调用 super.build()
    super.build(context); // <--- (Mixin 要求)

    // (将 widget.isBeginner 移到 build 方法内部)
    final isDarkMode = Provider.of<ThemeProvider>(context).themeMode == ThemeMode.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isBeginner ? '我的 (A路径)' : '我的 (B路径)'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: '退出登录',
            onPressed: () {
              Provider.of<AuthService>(context, listen: false).logout();
            },
          )
        ],
      ),
      body: ListView(
        // (ListView 默认就会保持滚动状态，
        //  但 AutomaticKeepAliveClientMixin 确保了 *整个页面* 不被销毁)
        children: [
          // --- 顶部区域 ---
          Container(
            padding: const EdgeInsets.all(24.0),
            color: Theme.of(context).primaryColor.withOpacity(0.1),
            child: Row(
              children: [
                const CircleAvatar(radius: 30, child: Icon(Icons.person, size: 30)),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.isBeginner ? "新手学员" : "进阶开发者",
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    Text(widget.isBeginner ? "已学 0 关" : "已学 0 章节 | 刷题 0 道"),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // --- 动态显示列表项 ---
          if (widget.isBeginner)
            ..._buildBeginnerList(context) // A 路径的列表
          else
            ..._buildAdvancedList(context), // B 路径的列表

          const Divider(height: 1),

          // --- 夜间模式 (共用) ---
          // (为了让状态保持，我们把它改为 Consumer)
          Consumer<ThemeProvider>(
              builder: (context, themeProvider, child) {
                return SwitchListTile(
                  title: const Text('夜间模式'),
                  secondary: Icon(themeProvider.themeMode == ThemeMode.dark ? Icons.dark_mode : Icons.light_mode),
                  value: themeProvider.themeMode == ThemeMode.dark,
                  onChanged: (value) {
                    Provider.of<ThemeProvider>(context, listen: false).toggleTheme(value);
                  },
                );
              }
          ),
        ],
      ),
    );
  }

  // --- A 路径的列表项 ---
  List<Widget> _buildBeginnerList(BuildContext context) {
    return [
      ListTile(
        leading: const Icon(Icons.emoji_events),
        title: const Text('我的徽章'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {},
      ),
      ListTile(
        leading: const Icon(Icons.checklist),
        title: const Text('我的错题'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {},
      ),
      ListTile(
        leading: const Icon(Icons.settings_backup_restore),
        title: const Text('切换到进阶模式'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {
          // TODO: 实现路径切换 API 和 AuthService
        },
      ),
    ];
  }

  // --- B 路径的列表项 ---
  List<Widget> _buildAdvancedList(BuildContext context) {
    return [
      ListTile(
        leading: const Icon(Icons.bookmark),
        title: const Text('我的收藏'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const BookmarkListPage(),
            ),
          );
        },
      ),
      ListTile(
        leading: const Icon(Icons.bar_chart),
        title: const Text('算法刷题统计'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {},
      ),
      ListTile(
        leading: const Icon(Icons.settings_backup_restore),
        title: const Text('切换到基础模式'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {
          // TODO: 实现路径切换 API 和 AuthService
        },
      ),
    ];
  }
}