import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/theme.dart';

class AppSidebar extends StatelessWidget {
  final String currentRoute;
  const AppSidebar({super.key, required this.currentRoute});

  static const _items = [
    _NavItem(icon: Icons.dashboard_rounded,    label: 'Dashboard',       route: '/dashboard'),
    _NavItem(icon: Icons.add_circle_outline_rounded, label: 'New Audit', route: '/new-audit'),
    _NavItem(icon: Icons.history_rounded,      label: 'Past Reports',    route: '/past-reports'),
    _NavItem(icon: Icons.smart_toy_rounded,    label: 'AI Assistant',    route: '/ai-assistant'),
    _NavItem(icon: Icons.monitor_heart_rounded, label: 'Real-Time Monitor', route: '/realtime-monitor'),
    _NavItem(icon: Icons.business_rounded,     label: 'Enterprise API',  route: '/enterprise'),
    _NavItem(icon: Icons.settings_rounded,     label: 'Settings',        route: '/settings'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 220,
      height: double.infinity,
      decoration: const BoxDecoration(
        color: AppTheme.overlayDark,
        border: Border(right: BorderSide(color: AppTheme.cardBorder)),
      ),
      child: Column(
        children: [
          // Logo
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(children: [
              Container(
                width: 34, height: 34,
                decoration: BoxDecoration(
                  color: AppTheme.accentGreen.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.remove_red_eye_rounded, color: AppTheme.accentGreen, size: 18),
              ),
              const SizedBox(width: 10),
              const Text('FairLens AI',
                  style: TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w700, fontSize: 15)),
            ]),
          ),
          const Divider(color: AppTheme.cardBorder, height: 1),
          const SizedBox(height: 8),

          // Nav items
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              children: _items.map((item) => _NavTile(
                item: item,
                isActive: currentRoute == item.route,
              )).toList(),
            ),
          ),

          // Sign out
          const Divider(color: AppTheme.cardBorder, height: 1),
          Padding(
            padding: const EdgeInsets.all(12),
            child: _SignOutButton(),
          ),
        ],
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;
  final String route;
  const _NavItem({required this.icon, required this.label, required this.route});
}

class _NavTile extends StatelessWidget {
  final _NavItem item;
  final bool isActive;
  const _NavTile({required this.item, required this.isActive});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 2),
      decoration: BoxDecoration(
        color: isActive ? AppTheme.accentGreen.withOpacity(0.1) : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        border: Border(
          left: BorderSide(
            color: isActive ? AppTheme.accentGreen : Colors.transparent,
            width: 3,
          ),
        ),
      ),
      child: ListTile(
        dense: true,
        leading: Icon(item.icon,
            color: isActive ? AppTheme.accentGreen : AppTheme.textSecondary, size: 20),
        title: Text(item.label,
            style: TextStyle(
              color: isActive ? AppTheme.accentGreen : AppTheme.textSecondary,
              fontSize: 13,
              fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
            )),
        onTap: () => context.go(item.route),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}

class _SignOutButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      leading: const Icon(Icons.logout_rounded, color: Color(0xFFFF4C4C), size: 20),
      title: const Text('Sign Out',
          style: TextStyle(color: Color(0xFFFF4C4C), fontSize: 13, fontWeight: FontWeight.w600)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      onTap: () async {
        await FirebaseAuth.instance.signOut();
        if (context.mounted) context.go('/');
      },
    );
  }
}
