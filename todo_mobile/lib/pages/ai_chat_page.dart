import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_service.dart';
import '../services/api_service.dart';

// (消息模型不变)
class _ChatMessage {
  final String text;
  final bool isUser;
  _ChatMessage({required this.text, required this.isUser});
}

class AiChatPage extends StatefulWidget {
  // 1. (新增) 构造函数，用于接收上下文
  final String? context;

  const AiChatPage({Key? key, this.context}) : super(key: key);

  @override
  State<AiChatPage> createState() => _AiChatPageState();
}

class _AiChatPageState extends State<AiChatPage> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ApiService _apiService = ApiService();

  late final String? _context; // 2. (新增) 用于保存上下文
  List<_ChatMessage> _messages = []; // 3. (修改) 初始化为空

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // 4. (修改) 初始化上下文和欢迎消息
    _context = widget.context;

    String welcomeMessage = "你好！我是你的 AI 助教。有什么 Java 问题吗？";
    if (_context != null) {
      welcomeMessage += "\n(我看到你正在查看: ${_context!})";
    }
    _messages = [_ChatMessage(text: welcomeMessage, isUser: false)];
  }

  // 5. (修改) 升级 _sendMessage 以发送 context
  Future<void> _sendMessage() async {
    if (_textController.text.isEmpty || _isLoading) return;

    final userMessageText = _textController.text;
    final userMessage = _ChatMessage(text: userMessageText, isUser: true);

    setState(() {
      _messages.add(userMessage);
      _isLoading = true;
      _textController.clear();
    });

    _scrollDown();

    try {
      final String? token = Provider.of<AuthService>(context, listen: false).token;

      // 6. (关键修改) 将 _context 传递给 API
      final response = await _apiService.chatWithAi(token, userMessageText, _context);
      final aiReply = response['reply'] ?? "抱歉，我暂时无法回答。";

      setState(() {
        _messages.add(_ChatMessage(text: aiReply, isUser: false));
      });

    } catch (e) {
      setState(() {
        _messages.add(_ChatMessage(text: "连接 AI 失败: $e", isUser: false));
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
      _scrollDown();
    }
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.only(
        topLeft: Radius.circular(20.0),
        topRight: Radius.circular(20.0),
      ),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('AI 助教'),
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.of(context).pop(),
          ),
          automaticallyImplyLeading: false,
        ),
        body: Column(
          children: [
            // 1. 聊天记录
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(16.0),
                itemCount: _messages.length,
                itemBuilder: (context, index) {
                  final message = _messages[index];
                  return _buildChatBubble(message);
                },
              ),
            ),

            // (AI 正在输入...)
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
                child: Row(
                  children: [
                    CircularProgressIndicator(strokeWidth: 2),
                    SizedBox(width: 12),
                    Text("AI 正在思考..."),
                  ],
                ),
              ),

            // 2. 输入框
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _textController,
                      decoration: const InputDecoration(
                        hintText: '输入你的问题...',
                        border: OutlineInputBorder(),
                      ),
                      // (在加载时禁用输入框)
                      enabled: !_isLoading,
                      onSubmitted: (value) => _sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.send),
                    // (在加载时禁用按钮)
                    onPressed: _isLoading ? null : _sendMessage,
                    style: IconButton.styleFrom(
                      backgroundColor: Theme.of(context).primaryColor,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // (辅助) 构建聊天气泡 (不变)
  Widget _buildChatBubble(_ChatMessage message) {
    final align = message.isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    final color = message.isUser
        ? Theme.of(context).primaryColor
        : Theme.of(context).colorScheme.secondaryContainer;
    final textColor = message.isUser
        ? Colors.white
        : Theme.of(context).colorScheme.onSecondaryContainer;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Column(
        crossAxisAlignment: align,
        children: [
          Container(
            padding: const EdgeInsets.all(12.0),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(12.0),
            ),
            child: Text(
                message.text,
                style: TextStyle(color: textColor, fontSize: 16)
            ),
          ),
        ],
      ),
    );
  }
}