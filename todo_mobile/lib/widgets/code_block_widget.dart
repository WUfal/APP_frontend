import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_highlight/flutter_highlight.dart';
import 'package:flutter_highlight/themes/github.dart';
import 'package:flutter_highlight/themes/dark.dart';

class CodeBlockWidget extends StatelessWidget {
  final String codeContent;
  final String language;

  const CodeBlockWidget({
    super.key,
    required this.codeContent,
    this.language = 'java', // 默认为java
  });


  @override
  Widget build(BuildContext context) {
    // 决定高亮主题 (暗色/亮色)
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor = isDarkMode ? const Color(0xFF1E1E1E) : const Color(0xFFF8F8F8);

    return Stack(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16.0),
          margin: const EdgeInsets.symmetric(vertical: 8.0),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(8.0),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: HighlightView(
              codeContent,
              language: language,
              theme: isDarkMode ? darkTheme : githubTheme,
              padding: const EdgeInsets.all(0),
              textStyle: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 14.0,
              ),
            ),
          ),
        ),

        Positioned(
          top: 12,
          right: 12,
          child: IconButton(
            icon: Icon(
              Icons.copy,
              size: 20.0,
              color: isDarkMode ? Colors.white70 : Colors.black54,
            ),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: codeContent));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('代码已复制到剪贴板'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
            tooltip: '复制',
          ),
        ),
      ],
    );
  }
}