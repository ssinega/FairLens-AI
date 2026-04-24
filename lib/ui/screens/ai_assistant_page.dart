import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../services/backend_service.dart';
import '../widgets/sidebar.dart';

class AIAssistantPage extends StatefulWidget {
  const AIAssistantPage({super.key});
  @override
  State<AIAssistantPage> createState() => _AIAssistantPageState();
}

class _AIAssistantPageState extends State<AIAssistantPage> {
  final _ctrl = TextEditingController();
  final _scroll = ScrollController();
  final List<Map<String, String>> _history = [];
  bool _typing = false;

  @override
  void dispose() { _ctrl.dispose(); _scroll.dispose(); super.dispose(); }

  Future<void> _send() async {
    final msg = _ctrl.text.trim();
    if (msg.isEmpty) return;
    setState(() { _history.add({'role': 'user', 'content': msg}); _typing = true; _ctrl.clear(); });
    _scrollDown();
    try {
      final reply = await context.read<BackendService>().chat(
        message: msg,
        conversationHistory: _history,
        auditContext: null,
      );
      if (mounted) setState(() { _history.add({'role': 'assistant', 'content': reply}); _typing = false; });
    } catch (e) {
      if (mounted) setState(() { _history.add({'role': 'assistant', 'content': '⚠️ $e'}); _typing = false; });
    }
    _scrollDown();
  }

  void _scrollDown() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
  });

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width > 900;
    return Scaffold(
      backgroundColor: AppTheme.primaryBg,
      body: Row(children: [
        if (isWide) const AppSidebar(currentRoute: '/ai-assistant'),
        Expanded(child: Column(children: [
          // Header
          Container(padding: const EdgeInsets.all(18), decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppTheme.cardBorder))),
            child: Row(children: [
              const Icon(Icons.smart_toy_rounded, color: AppTheme.accentGreen),
              const SizedBox(width: 10),
              const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('AI Fairness Assistant', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
                Text('Ask anything about bias, fairness, and your audits', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
              ]),
            ])),
          // Messages
          Expanded(child: _history.isEmpty
            ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Icon(Icons.smart_toy_rounded, color: AppTheme.accentGreen, size: 48),
                const SizedBox(height: 16),
                const Text('Ask me anything about AI fairness!', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16)),
                const SizedBox(height: 24),
                Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
                  'What is demographic parity?', 'How do I reduce bias?', 'Explain disparate impact rule',
                ].map((q) => GestureDetector(
                  onTap: () { _ctrl.text = q; _send(); },
                  child: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(color: AppTheme.cardSurface, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppTheme.cardBorder)),
                    child: Text(q, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12))),
                )).toList()),
              ]))
            : ListView.builder(
                controller: _scroll, padding: const EdgeInsets.all(20),
                itemCount: _history.length + (_typing ? 1 : 0),
                itemBuilder: (_, i) {
                  if (i == _history.length) return _TypingIndicator();
                  final m = _history[i];
                  final isUser = m['role'] == 'user';
                  return Align(
                    alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 12), constraints: const BoxConstraints(maxWidth: 560),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isUser ? AppTheme.accentGreen : AppTheme.cardSurface,
                        borderRadius: BorderRadius.circular(16),
                        border: isUser ? null : Border.all(color: AppTheme.cardBorder),
                      ),
                      child: Text(m['content'] ?? '', style: TextStyle(color: isUser ? Colors.black : AppTheme.textPrimary, fontSize: 14, height: 1.5)),
                    ),
                  );
                },
              )),
          // Input
          Container(padding: const EdgeInsets.all(16), decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppTheme.cardBorder))),
            child: Row(children: [
              Expanded(child: TextField(
                controller: _ctrl, onSubmitted: (_) => _send(),
                decoration: const InputDecoration(hintText: 'Ask about bias, fairness metrics, your audits...', contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12)),
                style: const TextStyle(color: AppTheme.textPrimary),
              )),
              const SizedBox(width: 12),
              ElevatedButton(onPressed: _typing ? null : _send, style: ElevatedButton.styleFrom(padding: const EdgeInsets.all(14)), child: const Icon(Icons.send_rounded)),
            ])),
        ])),
      ]),
    );
  }
}

class _TypingIndicator extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: Container(
      margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(color: AppTheme.cardSurface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppTheme.cardBorder)),
      child: const Row(mainAxisSize: MainAxisSize.min, children: [
        SizedBox(width: 8, height: 8, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.accentGreen)),
        SizedBox(width: 10),
        Text('AI is thinking...', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
      ]),
    ),
  );
}
