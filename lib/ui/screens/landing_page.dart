import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import 'package:google_fonts/google_fonts.dart';

class LandingPage extends StatefulWidget {
  const LandingPage({super.key});

  @override
  State<LandingPage> createState() => _LandingPageState();
}

class _LandingPageState extends State<LandingPage> {
  bool _signingIn = false;
  bool _checkingRedirect = true;
  Map<String, dynamic>? _globalStats;

  @override
  void initState() {
    super.initState();
    _handleRedirectAndLoad();
  }

  // Called on every load — handles Google redirect result AND checks
  // if user is already logged in (e.g. page refresh while authenticated)
  Future<void> _handleRedirectAndLoad() async {
    // 1. Check if already signed in
    final existing = FirebaseAuth.instance.currentUser;
    if (existing != null && mounted) {
      context.go('/dashboard');
      return;
    }

    // 2. Handle returning from Google signInWithRedirect
    try {
      final authService = context.read<AuthService>();
      await authService.getRedirectResult();
      if (!mounted) return;
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        context.go('/dashboard');
        return;
      }
    } catch (_) {}

    if (mounted) setState(() => _checkingRedirect = false);

    // 3. Load global stats for landing page banner (non-critical — fail silently)
    _loadGlobalStats();
  }

  Future<void> _loadGlobalStats() async {
    try {
      final stats = await context.read<FirestoreService>().getGlobalStats()
          .timeout(const Duration(seconds: 5), onTimeout: () => null);
      if (mounted) setState(() => _globalStats = stats);
    } catch (_) {
      // Firestore may be temporarily offline — silently ignore, stats are non-critical
    }
  }

  Future<void> _signIn() async {
    setState(() => _signingIn = true);
    try {
      await context.read<AuthService>().signInWithGoogle();
      // On web: signInWithRedirect navigates away — page reloads after Google
      // On mobile: getCredential returns directly
      if (mounted) setState(() => _signingIn = false);
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_friendlyError(e.code)), backgroundColor: AppTheme.accentRed, duration: const Duration(seconds: 6)),
        );
        setState(() => _signingIn = false);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Sign-in error: $e'), backgroundColor: AppTheme.accentRed, duration: const Duration(seconds: 8)),
        );
        setState(() => _signingIn = false);
      }
    }
  }

  String _friendlyError(String code) {
    switch (code) {
      case 'operation-not-allowed':
        return '❌ Google Sign-In is not enabled in Firebase Console.\nGo to: Authentication → Sign-in method → Google → Enable';
      case 'unauthorized-domain':
        return '❌ This domain is not authorized.\nGo to: Authentication → Settings → Authorized domains → Add localhost';
      case 'popup-closed-by-user':
        return 'Sign-in cancelled. Please try again.';
      case 'network-request-failed':
        return 'Network error. Check your internet connection.';
      default:
        return 'Sign-in failed [$code].';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_checkingRedirect) {
      return const Scaffold(
        backgroundColor: AppTheme.primaryBg,
        body: Center(child: CircularProgressIndicator(color: AppTheme.accentGreen, strokeWidth: 2)),
      );
    }

    final isWide = MediaQuery.of(context).size.width > 900;
    return Scaffold(
      backgroundColor: AppTheme.primaryBg,
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildHero(isWide),
            _buildGlobalImpactBanner(),
            _buildFeatureCards(),
            _buildUseCases(isWide),
            _buildFooter(),
          ],
        ),
      ),
    );
  }

  Widget _buildHero(bool isWide) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: isWide ? 80 : 24, vertical: 80),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.primaryBg, AppTheme.overlayDark, AppTheme.primaryBg],
        ),
      ),
      child: Column(
        children: [
          // Navbar
          Row(
            children: [
              Container(
                width: 36, height: 36,
                decoration: BoxDecoration(color: AppTheme.accentGreen.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
                child: const Icon(Icons.remove_red_eye_rounded, color: AppTheme.accentGreen, size: 20),
              ),
              const SizedBox(width: 10),
              const Text('FairLens AI', style: TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w700, fontSize: 18)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(border: Border.all(color: AppTheme.cardBorder), borderRadius: BorderRadius.circular(20)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Container(width: 6, height: 6, decoration: const BoxDecoration(color: AppTheme.accentGreen, shape: BoxShape.circle)),
                  const SizedBox(width: 6),
                  const Text('Powered by Google Gemini', style: TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
                ]),
              ),
            ],
          ),
          const SizedBox(height: 80),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.accentGreen.withOpacity(0.1), borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.accentGreen.withOpacity(0.3)),
            ),
            child: const Text('🏆 Google Solution Challenge 2026',
                style: TextStyle(color: AppTheme.accentGreen, fontWeight: FontWeight.w600, fontSize: 12)),
          ),
          const SizedBox(height: 28),
          Text(
            'AI That Audits AI\nfor Fairness',
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(color: AppTheme.textPrimary, fontSize: isWide ? 64 : 40, fontWeight: FontWeight.w800, height: 1.1),
          ),
          const SizedBox(height: 20),
          const Text(
            'Detect hidden bias in your datasets and ML models before they impact real people.\nGet actionable fairness insights powered by Google Gemini AI.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 18, height: 1.6),
          ),
          const SizedBox(height: 40),
          Wrap(
            spacing: 16, runSpacing: 16, alignment: WrapAlignment.center,
            children: [
              _SignInButton(onTap: _signIn, loading: _signingIn),
              OutlinedButton.icon(
                onPressed: () => _showDemoDialog(context),
                icon: const Icon(Icons.play_circle_outline_rounded, size: 18),
                label: const Text('Watch Demo'),
              ),
            ],
          ),
          const SizedBox(height: 60),
          Wrap(alignment: WrapAlignment.center, spacing: 32, runSpacing: 16, children: const [
            _StatPill(icon: Icons.shield_rounded,  label: 'EEOC Compliant'),
            _StatPill(icon: Icons.lock_rounded,    label: 'Privacy First'),
            _StatPill(icon: Icons.flash_on_rounded, label: '5 Fairness Metrics'),
            _StatPill(icon: Icons.api_rounded,     label: 'Enterprise API'),
          ]),
        ],
      ),
    );
  }

  void _showDemoDialog(BuildContext context) {
    showDialog(context: context, builder: (_) => AlertDialog(
      backgroundColor: AppTheme.cardSurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text('🎬 FairLens AI Demo', style: TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w700)),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('To run a live demo:', style: TextStyle(color: AppTheme.textSecondary, fontSize: 14)),
        const SizedBox(height: 12),
        _demoStep('1', 'Click "Start Free Audit with Google" to sign in'),
        _demoStep('2', 'Click "New Audit" in the sidebar'),
        _demoStep('3', 'Select the "Hiring" template'),
        _demoStep('4', 'Upload hiring_sample.csv from assets/sample_data/'),
        _demoStep('5', 'Select "hired" as target column, "gender" & "race" as sensitive'),
        _demoStep('6', 'Click "Run Fairness Audit" and watch Gemini analyze in real-time'),
      ]),
      actions: [ElevatedButton(onPressed: () { Navigator.pop(context); _signIn(); }, child: const Text('Sign In & Try Now'))],
    ));
  }

  Widget _demoStep(String num, String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(width: 22, height: 22, decoration: BoxDecoration(color: AppTheme.accentGreen, shape: BoxShape.circle),
        child: Center(child: Text(num, style: const TextStyle(color: Colors.black, fontSize: 11, fontWeight: FontWeight.w800)))),
      const SizedBox(width: 10),
      Expanded(child: Text(text, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13))),
    ]),
  );

  Widget _buildGlobalImpactBanner() {
    final totalAudits = _globalStats?['totalAudits'] ?? 0;
    final avgCredit   = _globalStats?['averageCreditScore'] ?? 0;
    final totalOrgs   = _globalStats?['totalOrganizations'] ?? 0;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [AppTheme.accentGreen.withOpacity(0.1), AppTheme.accentBlue.withOpacity(0.05)]),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.accentGreen.withOpacity(0.3)),
      ),
      child: Column(children: [
        const Text('🌍 Global Impact', style: TextStyle(color: AppTheme.accentGreen, fontWeight: FontWeight.w700, fontSize: 16)),
        const SizedBox(height: 16),
        Wrap(spacing: 40, runSpacing: 16, alignment: WrapAlignment.center, children: [
          _ImpactStat(value: '$totalAudits', label: 'Audits Completed'),
          _ImpactStat(value: '$avgCredit',   label: 'Avg Credit Score'),
          _ImpactStat(value: '$totalOrgs',   label: 'Organizations Protected'),
        ]),
        const SizedBox(height: 16),
        const Text('Join them in ensuring ethical AI', style: TextStyle(color: AppTheme.textSecondary, fontSize: 14)),
      ]),
    );
  }

  Widget _buildFeatureCards() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      child: Column(children: [
        const Text('Everything You Need for Ethical AI',
            style: TextStyle(color: AppTheme.textPrimary, fontSize: 28, fontWeight: FontWeight.w700), textAlign: TextAlign.center),
        const SizedBox(height: 8),
        const Text('Detect bias, explain unfair decisions, fix issues, monitor in real-time.',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 15), textAlign: TextAlign.center),
        const SizedBox(height: 40),
        Wrap(spacing: 16, runSpacing: 16, alignment: WrapAlignment.center, children: const [
          _FeatureCard(icon: '🔍', title: 'Detect Bias',        desc: '5 industry-standard fairness metrics calculated server-side with mathematical precision.'),
          _FeatureCard(icon: '🛠️', title: 'Fix & Remediate',   desc: 'Inverse frequency reweighting algorithm automatically reduces disparity in your dataset.'),
          _FeatureCard(icon: '📡', title: 'Monitor Real-Time',  desc: 'Check individual predictions for bias risk before they reach your users.'),
          _FeatureCard(icon: '💳', title: 'Fairness Credit Score', desc: 'Your AI system\'s ethical score on a 300-900 scale — understood by executives instantly.'),
          _FeatureCard(icon: '🤖', title: 'AI Assistant',       desc: 'Ask questions about your audit results in plain English. Powered by Gemini 1.5 Flash.'),
          _FeatureCard(icon: '🏭', title: 'Enterprise API',     desc: 'Integrate bias detection directly into your ML pipeline with 60 req/min on free tier.'),
        ]),
      ]),
    );
  }

  Widget _buildUseCases(bool isWide) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: isWide ? 80 : 24, vertical: 60),
      color: AppTheme.overlayDark,
      child: Column(children: [
        const Text('Real-World Use Cases', style: TextStyle(color: AppTheme.textPrimary, fontSize: 28, fontWeight: FontWeight.w700)),
        const SizedBox(height: 40),
        Wrap(spacing: 20, runSpacing: 20, alignment: WrapAlignment.center, children: const [
          _UseCaseCard(icon: '🏢', title: 'Hiring Bias',       subtitle: 'Male hired at 78%, Female at 54%',
              desc: 'HR teams can audit ATS systems to ensure gender and racial parity in hiring decisions.', tag: 'EEOC Compliant'),
          _UseCaseCard(icon: '🏦', title: 'Loan Approval',     subtitle: 'Race-based approval disparities',
              desc: 'Fintech and banks ensure Fair Lending Act compliance before deploying credit models.',   tag: 'ECOA / Fair Lending'),
          _UseCaseCard(icon: '🏥', title: 'Healthcare',        subtitle: 'Insurance-based treatment gaps',
              desc: 'Hospitals verify that treatment recommendations are equitable across patient demographics.', tag: 'Health Equity'),
        ]),
      ]),
    );
  }

  Widget _buildFooter() {
    return Container(
      padding: const EdgeInsets.all(32),
      child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.center, children: const [
          Icon(Icons.remove_red_eye_rounded, color: AppTheme.accentGreen, size: 18),
          SizedBox(width: 8),
          Text('FairLens AI', style: TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 8),
        const Text('Generated by FairLens AI | Powered by Google Gemini | Built for Google Solution Challenge 2026',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 11), textAlign: TextAlign.center),
      ]),
    );
  }
}

class _SignInButton extends StatelessWidget {
  final VoidCallback onTap;
  final bool loading;
  const _SignInButton({required this.onTap, required this.loading});
  @override
  Widget build(BuildContext context) => ElevatedButton.icon(
    onPressed: loading ? null : onTap,
    style: ElevatedButton.styleFrom(backgroundColor: AppTheme.accentGreen, padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 18), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
    icon: loading ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black)) : const Icon(Icons.g_mobiledata_rounded, size: 22, color: Colors.black),
    label: Text(loading ? 'Signing In...' : 'Start Free Audit with Google', style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w700, fontSize: 15)),
  );
}

class _StatPill extends StatelessWidget {
  final IconData icon; final String label;
  const _StatPill({required this.icon, required this.label});
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
    Icon(icon, color: AppTheme.accentGreen, size: 14),
    const SizedBox(width: 6),
    Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
  ]);
}

class _ImpactStat extends StatelessWidget {
  final String value, label;
  const _ImpactStat({required this.value, required this.label});
  @override
  Widget build(BuildContext context) => Column(children: [
    Text(value, style: const TextStyle(color: AppTheme.accentGreen, fontSize: 32, fontWeight: FontWeight.w800)),
    Text(label,  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
  ]);
}

class _FeatureCard extends StatelessWidget {
  final String icon, title, desc;
  const _FeatureCard({required this.icon, required this.title, required this.desc});
  @override
  Widget build(BuildContext context) => Container(
    width: 280, padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(color: AppTheme.cardSurface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppTheme.cardBorder)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(icon, style: const TextStyle(fontSize: 28)),
      const SizedBox(height: 10),
      Text(title, style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w700, fontSize: 15)),
      const SizedBox(height: 6),
      Text(desc,  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13, height: 1.5)),
    ]),
  );
}

class _UseCaseCard extends StatelessWidget {
  final String icon, title, subtitle, desc, tag;
  const _UseCaseCard({required this.icon, required this.title, required this.subtitle, required this.desc, required this.tag});
  @override
  Widget build(BuildContext context) => Container(
    width: 300, padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(color: AppTheme.cardSurface, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppTheme.cardBorder)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(icon, style: const TextStyle(fontSize: 32)),
      const SizedBox(height: 12),
      Text(title,    style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w700, fontSize: 18)),
      const SizedBox(height: 4),
      Text(subtitle, style: const TextStyle(color: AppTheme.accentRed, fontSize: 12, fontWeight: FontWeight.w600)),
      const SizedBox(height: 12),
      Text(desc,     style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13, height: 1.5)),
      const SizedBox(height: 14),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: AppTheme.accentGreen.withOpacity(0.1), borderRadius: BorderRadius.circular(8), border: Border.all(color: AppTheme.accentGreen.withOpacity(0.3))),
        child: Text(tag, style: const TextStyle(color: AppTheme.accentGreen, fontSize: 10, fontWeight: FontWeight.w700)),
      ),
    ]),
  );
}
