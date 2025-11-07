import 'package:flutter/material.dart';

import 'package:provider/provider.dart';

// 1. 导入 AuthService
import '../providers/auth_service.dart';

// 2. 导入 B 路径 (进阶) 的所有页面
import 'advanced_learn_page.dart';
import 'project_page.dart';
import 'algorithm_page.dart';
import 'profile_page.dart';

// 3. 导入 A 路径 (小白) 的所有页面
import 'beginner_learn_page.dart';
import 'exercise_page.dart';
// (A 路径的 Profile 我们复用 B 路径的，所以不需要 BeginnerProfilePage)
import 'ai_chat_page.dart';
class MainPage extends StatefulWidget {
  const MainPage({Key? key}) : super(key: key);

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  int _currentIndex = 0;

  // --- A 路径 (小白) 的页面和 Tab ---
  final List<Widget> _beginnerPages = [
    const BeginnerLearnPage(),
    const ExercisePage(),
    const ProfilePage(isBeginner: true), // <--- A 路径的 Profile
  ];
  final List<BottomNavigationBarItem> _beginnerTabs = const [
    BottomNavigationBarItem(icon: Icon(Icons.play_circle_fill), label: '学习'),
    BottomNavigationBarItem(icon: Icon(Icons.fitness_center), label: '练习'),
    BottomNavigationBarItem(icon: Icon(Icons.person), label: '我的'),
  ];

  // --- B 路径 (进阶) 的页面和 Tab ---
  final List<Widget> _advancedPages = [
    const AdvancedLearnPage(),
    const ProjectPage(),
    const AlgorithmPage(),
    const ProfilePage(isBeginner: false), // <--- B 路径的 Profile
  ];
  final List<BottomNavigationBarItem> _advancedTabs = const [
    BottomNavigationBarItem(icon: Icon(Icons.school), label: '学习'),
    BottomNavigationBarItem(icon: Icon(Icons.code), label: '项目'),
    BottomNavigationBarItem(icon: Icon(Icons.computer), label: '算法'),
    BottomNavigationBarItem(icon: Icon(Icons.person), label: '我的'),
  ];

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    // 4. (关键) 监听 AuthService 来决定显示哪个路径
    final String? path = Provider
        .of<AuthService>(context)
        .selectedPath;

    // 5. 根据路径选择对应的 UI 列表
    List<Widget> pages;
    List<BottomNavigationBarItem> tabs;

    if (path == "BEGINNER") {
      pages = _beginnerPages;
      tabs = _beginnerTabs;
    } else {
      // 默认或 "ADVANCED" 都走 B 路径
      pages = _advancedPages;
      tabs = _advancedTabs;
    }

    // 6. (安全检查) 如果路径切换导致索引越界, 自动重置到 0
    if (_currentIndex >= pages.length) {
      _currentIndex = 0;
    }

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex, // (当前显示的索引)
        children: pages, // (所有页面的列表)
      ), // 7. 显示动态的页面
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onTabTapped,
        type: BottomNavigationBarType.fixed,
        // 保证多于3个时样式不变
        selectedItemColor: Theme
            .of(context)
            .primaryColor,
        unselectedItemColor: Colors.grey,
        items: tabs, // 8. 显示动态的 Tab
      ),

      // --- ⬆️ (新增结束) ⬆️ ---
    );
  }
}
  // 3. (新增) 打开聊天界面的辅助方法
