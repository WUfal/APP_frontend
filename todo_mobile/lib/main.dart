import 'package:flutter/material.dart';
import 'pages/advanced_learn_page.dart'; // 导入我们的新页面

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Java 课程 App',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      // 将首页设置为我们的进阶学习页 (MVP)
      home: const AdvancedLearnPage(),
    );
  }
}