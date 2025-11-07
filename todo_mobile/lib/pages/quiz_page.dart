import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/quiz.dart';
import '../providers/auth_service.dart';
import '../services/api_service.dart';
import 'quiz_result_page.dart';

class QuizPage extends StatefulWidget {
  final QuizChapterSummary chapter;
  const QuizPage({Key? key, required this.chapter}) : super(key: key);

  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> {
  Future<List<QuizQuestionDto>>? _questionsFuture;
  late ApiService _apiService;

  final Map<int, int> _selectedAnswers = {};
  bool _isSubmitting = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _apiService = Provider.of<ApiService>(context, listen: false);
    final String? token = Provider.of<AuthService>(context, listen: false).token;
    if (_questionsFuture == null) {
      final String? token = Provider.of<AuthService>(context, listen: false).token;
      _questionsFuture = _apiService.fetchQuizQuestions(token, widget.chapter.id);
    }
  }
  // --- ⬇️ (修改) 1. _submit 方法现在接收 "questions" 列表 ---
  Future<void> _submit(List<QuizQuestionDto> questions) async {
    setState(() { _isSubmitting = true; });
    try {
      final String? token = Provider.of<AuthService>(context, listen: false).token;
      final result = await _apiService.submitQuiz(token, widget.chapter.id, _selectedAnswers);
      if (mounted) {
        // --- ⬇️ (修改) 2. (修复) 直接使用传入的 "questions" 列表 ---
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => QuizResultPage(
              result: result,
              questions: questions, // <--- (修复了 await 错误)
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("提交失败: $e")),
        );
      }
    } finally {
      if (mounted) { setState(() { _isSubmitting = false; }); }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.chapter.title),
      ),
      body: FutureBuilder<List<QuizQuestionDto>>(
        future: _questionsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text("加载题目失败: ${snapshot.error}"));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text("本章节暂无题目"));
          }

          // (关键) 我们在这里拿到了题目列表
          final questions = snapshot.data!;

          return Column(
            children: [
              Expanded(
                child: PageView.builder(
                  itemCount: questions.length,
                  itemBuilder: (context, index) {
                    return _buildQuestionCard(questions[index], index + 1, questions.length);
                  },
                ),
              ),
              // 提交按钮
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: _isSubmitting
                    ? const CircularProgressIndicator()
                    : FilledButton(
                  // --- ⬇️ (修改) 3. 将 "questions" 传入 _submit ---
                  onPressed: () => _submit(questions),
                  style: FilledButton.styleFrom(
                      minimumSize: const Size(double.infinity, 50)
                  ),
                  child: const Text('提 交 答 案'),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // (辅助) 构建单个问题卡片
  Widget _buildQuestionCard(QuizQuestionDto question, int number, int total) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
              '第 $number 题 / 共 $total 题',
              style: Theme.of(context).textTheme.headlineSmall
          ),
          const SizedBox(height: 16),
          Text(
              question.text,
              style: Theme.of(context).textTheme.titleLarge
          ),
          const SizedBox(height: 24),

          ...question.options.map((option) {
            return RadioListTile<int>(
              title: Text(option.text),
              value: option.id,
              groupValue: _selectedAnswers[question.id],
              onChanged: (int? value) {
                setState(() {
                  if (value != null) {
                    _selectedAnswers[question.id] = value;
                  }
                });
              },
            );
          }),
        ],
      ),
    );
  }
}