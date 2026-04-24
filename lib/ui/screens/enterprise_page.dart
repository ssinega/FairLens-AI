import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/theme.dart';
import '../../services/backend_service.dart';
import '../../services/firestore_service.dart';
import '../widgets/sidebar.dart';

class EnterprisePage extends StatefulWidget {
  const EnterprisePage({super.key});
  @override
  State<EnterprisePage> createState() => _EnterprisePageState();
}

class _EnterprisePageState extends State<EnterprisePage> {
  bool _generatingKey = false;
  String? _newKey;

  Future<void> _generateKey() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    setState(() => _generatingKey = true);
    try {
      final key = await context.read<BackendService>().generateEnterpriseKey(user.uid);
      setState(() => _newKey = key);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: AppTheme.accentRed));
    } finally {
      if (mounted) setState(() => _generatingKey = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final isWide = MediaQuery.of(context).size.width > 900;

    return Scaffold(
      backgroundColor: AppTheme.primaryBg,
      body: Row(children: [
        if (isWide) const AppSidebar(currentRoute: '/enterprise'),
        Expanded(child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Enterprise API', style: TextStyle(color: AppTheme.textPrimary, fontSize: 24, fontWeight: FontWeight.w700)),
                Text('Integrate FairLens directly into your ML pipeline', style: TextStyle(color: AppTheme.textSecondary, fontSize: 14)),
              ]),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: AppTheme.accentOrange.withOpacity(0.15), borderRadius: BorderRadius.circular(8), border: Border.all(color: AppTheme.accentOrange.withOpacity(0.4))),
                child: const Text('60 req/min Free Tier', style: TextStyle(color: AppTheme.accentOrange, fontWeight: FontWeight.w700, fontSize: 12)),
              ),
            ]),
            const SizedBox(height: 28),
            // API Key Generation
            _SectionCard(
              title: 'API Key Management',
              icon: Icons.key_rounded,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Generate an API key to use the Enterprise endpoints from your application.', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13, height: 1.5)),
                const SizedBox(height: 20),
                if (_newKey != null) ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: AppTheme.overlayDark, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppTheme.accentGreen.withOpacity(0.4))),
                    child: Row(children: [
                      Expanded(child: Text(_newKey!, style: const TextStyle(color: AppTheme.accentGreen, fontFamily: 'monospace', fontSize: 13), overflow: TextOverflow.ellipsis)),
                      IconButton(
                        onPressed: () { Clipboard.setData(ClipboardData(text: _newKey!)); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Copied!'), backgroundColor: AppTheme.accentGreen)); },
                        icon: const Icon(Icons.copy_rounded, size: 18),
                        color: AppTheme.accentGreen,
                      ),
                    ]),
                  ),
                  const SizedBox(height: 8),
                  const Text('⚠️ Save this key — it won\'t be shown again.', style: TextStyle(color: AppTheme.accentOrange, fontSize: 12)),
                  const SizedBox(height: 16),
                ],
                ElevatedButton.icon(
                  onPressed: _generatingKey ? null : _generateKey,
                  icon: _generatingKey ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black)) : const Icon(Icons.add_rounded),
                  label: Text(_generatingKey ? 'Generating...' : 'Generate API Key'),
                ),
                const SizedBox(height: 20),
                if (user != null) StreamBuilder<List<Map<String, dynamic>>>(
                  stream: context.read<FirestoreService>().streamEnterpriseKeys(user.uid),
                  builder: (ctx, snap) {
                    if (!snap.hasData || snap.data!.isEmpty) return const SizedBox.shrink();
                    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Your Keys', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      ...snap.data!.map((k) => Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: AppTheme.cardSurface, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppTheme.cardBorder)),
                        child: Row(children: [
                          const Icon(Icons.vpn_key_rounded, color: AppTheme.textSecondary, size: 16),
                          const SizedBox(width: 10),
                          Expanded(child: Text('${(k['key'] as String? ?? '').substring(0, 10)}...•••••••', style: const TextStyle(color: AppTheme.textPrimary, fontFamily: 'monospace', fontSize: 12))),
                          Text('${k['requestCount'] ?? 0} reqs', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
                          const SizedBox(width: 8),
                          Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(color: AppTheme.accentGreen.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
                            child: const Text('ACTIVE', style: TextStyle(color: AppTheme.accentGreen, fontSize: 10, fontWeight: FontWeight.w700)),
                          ),
                        ]),
                      )),
                    ]);
                  },
                ),
              ]),
            ),
            const SizedBox(height: 24),
            // API Docs
            _SectionCard(
              title: 'API Reference',
              icon: Icons.code_rounded,
              child: Column(children: [
                _EndpointDoc(
                  method: 'POST', path: '/api/enterprise/check',
                  desc: 'Check a single prediction for bias risk. Returns biasRisk, affectedGroup, confidence, explanation.',
                  headers: 'x-api-key: fl_your_api_key\nContent-Type: application/json',
                  body: '{\n  "prediction": {"age": 35, "score": 72},\n  "sensitiveAttributes": {"gender": "female"},\n  "modelId": "my-hiring-model"\n}',
                  example: '{\n  "biasRisk": "HIGH",\n  "affectedGroup": "female",\n  "confidence": 0.87,\n  "fairnessCreditScore": 480,\n  "recommendation": "Review threshold for female group"\n}',
                ),
                const SizedBox(height: 16),
                _EndpointDoc(
                  method: 'GET', path: '/api/health',
                  desc: 'Health check. Returns status and version.',
                  headers: '',
                  body: '',
                  example: '{"status": "ok", "version": "1.0.0"}',
                ),
              ]),
            ),
            const SizedBox(height: 24),
            _SectionCard(
              title: 'Rate Limits & Compliance',
              icon: Icons.speed_rounded,
              child: Wrap(spacing: 16, runSpacing: 12, children: const [
                _LimitCard('Free Tier', '60 req/min', AppTheme.accentGreen),
                _LimitCard('Max File Size', '50 MB CSV', AppTheme.accentBlue),
                _LimitCard('Retention', '24 hr auto-delete', AppTheme.accentOrange),
                _LimitCard('Encryption', 'TLS 1.3 in transit', AppTheme.accentGreen),
              ]),
            ),
          ]),
        )),
      ]),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;
  const _SectionCard({required this.title, required this.icon, required this.child});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: AppTheme.cardSurface, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppTheme.cardBorder)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, color: AppTheme.accentBlue, size: 20),
          const SizedBox(width: 10),
          Text(title, style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w700, fontSize: 16)),
        ]),
        const SizedBox(height: 20),
        child,
      ]),
    );
  }
}

class _EndpointDoc extends StatelessWidget {
  final String method, path, desc, headers, body, example;
  const _EndpointDoc({required this.method, required this.path, required this.desc, required this.headers, required this.body, required this.example});
  @override
  Widget build(BuildContext context) {
    final isPost = method == 'POST';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppTheme.primaryBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.cardBorder)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(color: (isPost ? AppTheme.accentGreen : AppTheme.accentBlue).withOpacity(0.15), borderRadius: BorderRadius.circular(6)),
            child: Text(method, style: TextStyle(color: isPost ? AppTheme.accentGreen : AppTheme.accentBlue, fontWeight: FontWeight.w700, fontSize: 11))),
          const SizedBox(width: 10),
          Text(path, style: const TextStyle(color: AppTheme.textPrimary, fontFamily: 'monospace', fontWeight: FontWeight.w600, fontSize: 13)),
        ]),
        const SizedBox(height: 8),
        Text(desc, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12, height: 1.4)),
        if (headers.isNotEmpty) ...[
          const SizedBox(height: 12),
          const Text('Headers:', style: TextStyle(color: AppTheme.textSecondary, fontSize: 11, fontWeight: FontWeight.w600)),
          Container(margin: const EdgeInsets.only(top: 4), padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: AppTheme.cardSurface, borderRadius: BorderRadius.circular(8)),
            child: Text(headers, style: const TextStyle(color: AppTheme.accentBlue, fontFamily: 'monospace', fontSize: 11))),
        ],
        if (body.isNotEmpty) ...[
          const SizedBox(height: 8),
          const Text('Request Body:', style: TextStyle(color: AppTheme.textSecondary, fontSize: 11, fontWeight: FontWeight.w600)),
          Container(margin: const EdgeInsets.only(top: 4), padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: AppTheme.cardSurface, borderRadius: BorderRadius.circular(8)),
            child: Text(body, style: const TextStyle(color: AppTheme.accentOrange, fontFamily: 'monospace', fontSize: 11))),
        ],
        const SizedBox(height: 8),
        const Text('Response:', style: TextStyle(color: AppTheme.textSecondary, fontSize: 11, fontWeight: FontWeight.w600)),
        Container(margin: const EdgeInsets.only(top: 4), padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: AppTheme.cardSurface, borderRadius: BorderRadius.circular(8)),
          child: Text(example, style: const TextStyle(color: AppTheme.accentGreen, fontFamily: 'monospace', fontSize: 11))),
      ]),
    );
  }
}

class _LimitCard extends StatelessWidget {
  final String label, value;
  final Color color;
  const _LimitCard(this.label, this.value, this.color);
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 160,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: color.withOpacity(0.08), borderRadius: BorderRadius.circular(12), border: Border.all(color: color.withOpacity(0.3))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
        const SizedBox(height: 4),
        Text(value, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 16)),
      ]),
    );
  }
}
