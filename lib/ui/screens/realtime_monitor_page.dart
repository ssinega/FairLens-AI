import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/theme.dart';
import '../../services/backend_service.dart';
import '../widgets/sidebar.dart';

class RealtimeMonitorPage extends StatefulWidget {
  const RealtimeMonitorPage({super.key});
  @override
  State<RealtimeMonitorPage> createState() => _RealtimeMonitorPageState();
}

class _RealtimeMonitorPageState extends State<RealtimeMonitorPage> {
  final _predCtrl = TextEditingController(text: '{"age": 35, "education": "Bachelor", "experience_years": 8}');
  final _attrCtrl = TextEditingController(text: '{"gender": "female", "race": "black"}');
  bool _loading = false;
  Map<String, dynamic>? _result;
  String? _error;

  @override
  void dispose() { _predCtrl.dispose(); _attrCtrl.dispose(); super.dispose(); }

  Future<void> _check() async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    setState(() { _loading = true; _result = null; _error = null; });
    try {
      final result = await context.read<BackendService>().realtimeCheck(
        predictionJson: _predCtrl.text,
        sensitiveAttributesJson: _attrCtrl.text,
        userId: uid,
      );
      if (mounted) setState(() { _result = result; _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = '$e'; _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width > 900;
    return Scaffold(
      backgroundColor: AppTheme.primaryBg,
      body: Row(children: [
        if (isWide) const AppSidebar(currentRoute: '/realtime-monitor'),
        Expanded(child: Column(children: [
          Container(padding: const EdgeInsets.all(18), decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppTheme.cardBorder))),
            child: const Row(children: [
              Icon(Icons.monitor_heart_rounded, color: AppTheme.accentGreen),
              SizedBox(width: 10),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Real-Time Bias Monitor', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
                Text('Check individual predictions for bias risk before they reach users', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
              ]),
            ])),
          Expanded(child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // Input
              const Text('Prediction Data (JSON)', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              _JsonInput(controller: _predCtrl, hint: '{"age": 35, "education": "Bachelor"}'),
              const SizedBox(height: 20),
              const Text('Sensitive Attributes (JSON)', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              _JsonInput(controller: _attrCtrl, hint: '{"gender": "female", "race": "black"}'),
              const SizedBox(height: 24),
              SizedBox(width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _loading ? null : _check,
                  icon: _loading ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black)) : const Icon(Icons.search_rounded),
                  label: Text(_loading ? 'Analyzing...' : 'Check Bias Risk'),
                  style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                )),
              const SizedBox(height: 24),
              if (_error != null) Container(
                padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: AppTheme.accentRed.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                child: Text('❌ $_error', style: const TextStyle(color: AppTheme.accentRed, fontSize: 13))),
              if (_result != null) _ResultCard(result: _result!),
            ]),
          )),
        ])),
      ]),
    );
  }
}

class _JsonInput extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  const _JsonInput({required this.controller, required this.hint});
  @override
  Widget build(BuildContext context) => TextField(
    controller: controller, maxLines: 4,
    style: const TextStyle(color: AppTheme.textPrimary, fontFamily: 'monospace', fontSize: 13),
    decoration: InputDecoration(hintText: hint, contentPadding: const EdgeInsets.all(14)),
  );
}

class _ResultCard extends StatelessWidget {
  final Map<String, dynamic> result;
  const _ResultCard({required this.result});
  @override
  Widget build(BuildContext context) {
    final risk = result['riskLevel'] ?? 'UNKNOWN';
    final group = result['affectedGroup'] ?? 'N/A';
    final confidence = ((result['confidence'] ?? 0) * 100).toStringAsFixed(0);
    final explanation = result['explanation'] ?? 'No explanation available.';
    final color = risk == 'HIGH' ? const Color(0xFFFF4C4C) : risk == 'MEDIUM' ? const Color(0xFFFFB347) : const Color(0xFF00C896);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: AppTheme.cardSurface, borderRadius: BorderRadius.circular(16), border: Border.all(color: color.withOpacity(0.4))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
            child: Text('$risk RISK', style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 13))),
          const SizedBox(width: 16),
          Text('Confidence: $confidence%', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          const Text('Affected Group: ', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
          Text(group, style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w700, fontSize: 13)),
        ]),
        const SizedBox(height: 12),
        Text(explanation, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13, height: 1.5)),
      ]),
    );
  }
}
