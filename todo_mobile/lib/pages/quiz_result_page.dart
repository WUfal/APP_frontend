import 'package:flutter/material.dart';
import 'package:percent_indicator/percent_indicator.dart'; // 需要新依赖
import '../models/quiz.dart';

class QuizResultPage extends StatelessWidget {
  final QuizResultResponse result;
  final List<QuizQuestionDto> questions; // (从上一页传入)

  const QuizResultPage({
    Key? key,
    required this.result,
    required this.questions
  }) : super(key: key);

  // (辅助) 获取正确答案的文本
  String _getCorrectAnswerText(QuizQuestionDto question) {
    final int? correctOptionId = result.correctAnswersMap[question.id.toString()];
    if (correctOptionId == null) return "N/A";

    return question.options
        .firstWhere((opt) => opt.id == correctOptionId, orElse: () => QuizOptionDto(id: -1, text: "N/A"))
        .text;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('测验结果'),
        // (禁用返回按钮，强制用户点“完成”)
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // 1. 分数环
            CircularPercentIndicator(
              radius: 80.0,
              lineWidth: 12.0,
              percent: result.score / 100.0,
              center: Text(
                "${result.score.toStringAsFixed(1)}%",
                style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
              ),
              progressColor: Colors.green,
              backgroundColor: Colors.grey.shade300,
            ),
            const SizedBox(height: 24),

            // 2. 统计
            Text(
              "答对 ${result.correctAnswers} / ${result.totalQuestions} 题",
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const Divider(height: 48),

            // 3. (关键) 错题解析
            Text(
                "错题解析",
                style: Theme.of(context).textTheme.titleLarge
            ),
            const SizedBox(height: 16),

            ...questions.map((q) {
              // (我们只显示答错的题)
              final int? correctOptionId = result.correctAnswersMap[q.id.toString()];
              // (这里需要一个逻辑来判断用户是否答对了...
              //  为了简单，我们先显示所有题的答案)

              return Card(
                margin: const EdgeInsets.symmetric(vertical: 8),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("题目: ${q.text}", style: const TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Text(
                          "正确答案: ${_getCorrectAnswerText(q)}",
                          style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),

            const SizedBox(height: 32),

            // 4. 返回按钮
            FilledButton(
              onPressed: () {
                // (返回到 [练习] Tab 列表页)
                Navigator.pop(context);
              },
              child: const Text('完 成'),
            ),
          ],
        ),
      ),
    );
  }
}