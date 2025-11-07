import 'package:flutter/material.dart';

// 1. 我们使用 Flutter 内置的 ChangeNotifier 来“通知”界面更新
class ThemeProvider with ChangeNotifier {

  // 2. 内部状态：默认为亮色模式
  ThemeMode _themeMode = ThemeMode.light;

  // 3. Getter：让外部可以读取当前状态
  ThemeMode get themeMode => _themeMode;

  // 4. 关键方法：切换主题
  void toggleTheme(bool isDarkMode) {
    _themeMode = isDarkMode ? ThemeMode.dark : ThemeMode.light;

    // 5. 通知所有“监听”这个状态的 Widget 更新！
    notifyListeners();
  }
}