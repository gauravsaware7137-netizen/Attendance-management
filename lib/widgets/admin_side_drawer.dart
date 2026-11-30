import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/admin_provider.dart';
import '../theme/app_theme.dart';
import 'app_logo.dart';

/// Clean, professional, simplified side navigation drawer for Attendance Admin.
/// Provides direct access to Dashboard, Employee Management, and Inventory Management.
class AdminSideDrawer extends StatelessWidget {
  const AdminSideDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AdminProvider>();
    final currentIndex = provider.mainTabIndex;
    final totalStaff = provider.totalEmployeesCount;
    final presentToday = provider.presentCount;
    final totalInventory = provider.totalInventoryItemsCount;
    final lowStockCount = provider.lowStockItemsCount;

    return Drawer(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 16,
      width: 300,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topRight: Radius.circular(20),
          bottomRight: Radius.circular(20),
        ),
      ),
      child: SafeArea(
        top: false,
        bottom: true,
        child: Column(
          children: [
            // 1. Header with Brand & Live Metrics
            _buildDrawerHeader(context, provider, totalStaff, presentToday),

            // 2. Navigation Menu List - Simplified to 3 Core Sections
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                children: [
                  _buildSectionHeader('MAIN MENU'),
                  const SizedBox(height: 4),

                  // 1. Dashboard (Index 0)
                  _buildNavItem(
                    context: context,
                    provider: provider,
                    index: 0,
                    currentIndex: currentIndex,
                    icon: Icons.dashboard_outlined,
                    activeIcon: Icons.dashboard_rounded,
                    title: 'Dashboard',
                    onTap: () {
                      Navigator.of(context).pop();
                      provider.setMainTabIndex(0);
                    },
                  ),
                  const SizedBox(height: 4),

                  // 2. Employee Management (Index 1)
                  _buildNavItem(
                    context: context,
                    provider: provider,
                    index: 1,
                    currentIndex: currentIndex,
                    icon: Icons.people_alt_outlined,
                    activeIcon: Icons.people_alt_rounded,
                    title: 'Employee Management',
                    badge: totalStaff > 0 ? '$totalStaff' : null,
                    badgeColor: AppTheme.primary,
                    onTap: () {
                      Navigator.of(context).pop();
                      provider.navigateToEmployeeManagement();
                    },
                  ),
                  const SizedBox(height: 4),

                  // 3. Inventory Management (Index 2)
                  _buildNavItem(
                    context: context,
                    provider: provider,
                    index: 2,
                    currentIndex: currentIndex,
                    icon: Icons.inventory_2_outlined,
                    activeIcon: Icons.inventory_2_rounded,
                    title: 'Stock Management',
                    badge: lowStockCount > 0
                        ? '$lowStockCount Low'
                        : (totalInventory > 0 ? '$totalInventory' : null),
                    badgeColor:
                        lowStockCount > 0 ? const Color(0xFFD97706) : AppTheme.primary,
                    onTap: () {
                      Navigator.of(context).pop();
                      provider.navigateToInventory();
                    },
                  ),
                ],
              ),
            ),

            // 3. Compact Footer
            _buildDrawerFooter(),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Top Header with Branding & Live Cloud Indicator
  // ---------------------------------------------------------------------------
  Widget _buildDrawerHeader(
    BuildContext context,
    AdminProvider provider,
    int totalStaff,
    int presentToday,
  ) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        18,
        MediaQuery.of(context).padding.top + 16,
        18,
        16,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0F172A), // Slate 900
            Color(0xFF1E293B), // Slate 800
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.25),
                    width: 1.5,
                  ),
                ),
                child: const AppLogo(size: 38, isDark: true),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: const Color(0xFF10B981).withValues(alpha: 0.45),
                    width: 1,
                  ),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.cloud_done_rounded, size: 12, color: Color(0xFF34D399)),
                    SizedBox(width: 4),
                    Text(
                      'Live Cloud',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF34D399),
                        letterSpacing: 0.2,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Attendance Admin',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'ENTERPRISE MANAGEMENT SUITE',
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: Colors.white.withValues(alpha: 0.55),
            ),
          ),
          const SizedBox(height: 12),
          // Live Quick Counters
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.1),
              ),
            ),
            child: Row(
              children: [
                Expanded(child: _buildHeaderMetric('Total Staff', '$totalStaff')),
                Container(width: 1, height: 20, color: Colors.white.withValues(alpha: 0.15)),
                Expanded(child: _buildHeaderMetric('Present', '$presentToday', center: true)),
                Container(width: 1, height: 20, color: Colors.white.withValues(alpha: 0.15)),
                Expanded(
                  child: _buildHeaderMetric(
                    'Advances',
                    '₹${provider.totalOutstandingAdvances.toStringAsFixed(0)}',
                    alignRight: true,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderMetric(String label, String value,
      {bool center = false, bool alignRight = false}) {
    return Column(
      crossAxisAlignment: center
          ? CrossAxisAlignment.center
          : (alignRight ? CrossAxisAlignment.end : CrossAxisAlignment.start),
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w500,
            color: Colors.white.withValues(alpha: 0.6),
          ),
        ),
        const SizedBox(height: 1),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Category Section Header
  // ---------------------------------------------------------------------------
  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 4, 10, 6),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
          color: Color(0xFF94A3B8), // Slate 400
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Navigation Tile (Direct Tab Switch - Clean single line)
  // ---------------------------------------------------------------------------
  Widget _buildNavItem({
    required BuildContext context,
    required AdminProvider provider,
    required int index,
    required int currentIndex,
    required IconData icon,
    required IconData activeIcon,
    required String title,
    String? badge,
    Color? badgeColor,
    VoidCallback? onTap,
  }) {
    final isSelected = currentIndex == index;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 2),
      decoration: BoxDecoration(
        color: isSelected ? AppTheme.primaryLight : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        border: isSelected
            ? Border.all(color: AppTheme.primary.withValues(alpha: 0.25), width: 1.2)
            : null,
      ),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        dense: false,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        leading: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: isSelected
                ? AppTheme.primary
                : const Color(0xFFF1F5F9), // Slate 100
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            isSelected ? activeIcon : icon,
            size: 20,
            color: isSelected ? Colors.white : const Color(0xFF475569),
          ),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
            color: isSelected ? AppTheme.primary : AppTheme.textDark,
            letterSpacing: -0.2,
          ),
        ),
        trailing: badge != null
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: (badgeColor ?? AppTheme.primary).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  badge,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: badgeColor ?? AppTheme.primary,
                  ),
                ),
              )
            : (isSelected
                ? const Icon(Icons.arrow_forward_ios_rounded,
                    size: 13, color: AppTheme.primary)
                : null),
        onTap: onTap ??
            () {
              Navigator.of(context).pop(); // Close drawer
              provider.setMainTabIndex(index);
            },
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Footer with Version & Information
  // ---------------------------------------------------------------------------
  Widget _buildDrawerFooter() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: Color(0xFFF8FAFC),
        border: Border(
          top: BorderSide(color: Color(0xFFF1F5F9), width: 1.2),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Attendance Admin v2.4',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF475569),
                  ),
                ),
                SizedBox(height: 1),
                Text(
                  'Firestore Cloud Connected',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    color: Color(0xFF94A3B8),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFFE2E8F0),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Text(
              'PRO',
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                color: Color(0xFF334155),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
