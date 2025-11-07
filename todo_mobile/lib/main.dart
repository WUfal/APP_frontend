import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'pages/path_selection_page.dart';
import 'providers/theme_provider.dart';
import 'providers/auth_service.dart';
import 'pages/main_page.dart';
import 'pages/login_page.dart';
import 'providers/bookmark_provider.dart';
import 'services/api_service.dart';
import 'providers/progress_provider.dart';
void main() {
  // 3. (关键) 使用 MultiProvider 注入 *所有* 的管家
  runApp(
    MultiProvider(
      providers: [
        // 3. (不变) 基础 Provider
        ChangeNotifierProvider(create: (context) => ThemeProvider()),

        // 4. (修改) AuthService 必须在 BookmarkProvider *之前*
        ChangeNotifierProvider(create: (context) => AuthService()),
        Provider(create: (context) => ApiService()),
        // 5. (关键新增) ProxyProvider (代理)
        // 它会“监听” AuthService (第一个泛型)
        // 并且“提供” BookmarkProvider (第二个泛型)
        ChangeNotifierProxyProvider<AuthService, BookmarkProvider>(
          // (创建 BookmarkProvider 的实例)
          create: (context) => BookmarkProvider(),

          // (当 AuthService 发生 *变化* (登录/登出) 时，这个 'update' 会被调用)
          update: (context, authService, previousBookmarkProvider) {
            // (如果 previousBookmarkProvider 是 null, 就返回一个新实例)
            final bookmarkProvider = previousBookmarkProvider ?? BookmarkProvider();

            if (authService.isAuthenticated && authService.selectedPath == "ADVANCED") {
              // --- ⬇️ (关键修复) ⬇️ ---
              // (只在 token 变化时 (新登录) 才加载)
              if (bookmarkProvider.loadedToken != authService.token) {
                bookmarkProvider.loadBookmarks(authService.token);
              }
              // --- ⬆️ (修复结束) ⬆️ ---
            } else {
              bookmarkProvider.clearOnLogout();
            }
            return bookmarkProvider;
          },
        ),
// (A 路径 - 小白) - 监听 AuthService
        ChangeNotifierProxyProvider<AuthService, ProgressProvider>(
          create: (context) => ProgressProvider(),
          update: (context, authService, provider) {
            final progressProvider = provider ?? ProgressProvider();
            // (关键：只在 A 路径时加载)
            if (authService.isAuthenticated && authService.selectedPath == "BEGINNER") {
              // --- ⬇️ (关键修复) ⬇️ ---
              // (只在 token 变化时 (新登录) 才加载)
              if (progressProvider.loadedToken != authService.token) {
                progressProvider.loadProgress(authService.token);
              }
              // --- ⬆️ (修复结束) ⬆️ ---
            } else {
              progressProvider.clearOnLogout();
            }
            return progressProvider;
          },
        ),
        // --- ⬆️ (新增结束) ⬆️ ---
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // 4. 监听 ThemeProvider
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {

        // 5. 返回 MaterialApp
        return MaterialApp(
          title: 'Java 课程 App',
          themeMode: themeProvider.themeMode,
          theme: ThemeData(
            brightness: Brightness.light,
            primarySwatch: Colors.blue,
            useMaterial3: true,
            canvasColor: Colors.white,
          ),
          darkTheme: ThemeData(
            brightness: Brightness.dark,
            primarySwatch: Colors.blue,
            useMaterial3: true,
          ),
          debugShowCheckedModeBanner: false,

          // 6. (关键) App 的“门卫”
          // 我们不再直接显示 MainPage
          // 而是监听 AuthService 的状态
          home: Consumer<AuthService>(
            builder: (context, authService, _) {

              // 1. 状态一：加载中 (正在 initAuth)
              if (authService.isLoading) {
                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              }

              // 2. 状态二：未认证
              if (!authService.isAuthenticated) {
                return const LoginPage();
              }

              // 3. 状态三：已认证，但未选择路径
              if (authService.selectedPath == null) {
                return PathSelectionPage();
              }

              // 4. 状态四：已认证，且已选择路径
              return  MainPage();
            },
          ),
        );
      },
    );
  }
}