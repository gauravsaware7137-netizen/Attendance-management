import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/admin_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/professional_slide_view.dart';
import '../widgets/qr_attendance_kiosk_sheet.dart';
import 'admin_lock_screen.dart';
import 'dashboard_overview_screen.dart';
import 'employee_management_screen.dart';
import 'inventory_screen.dart';

class AdminMainScreen extends StatefulWidget {
  const AdminMainScreen({super.key});

  @override
  State<AdminMainScreen> createState() => _AdminMainScreenState();
}

class _AdminMainScreenState extends State<AdminMainScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _screens = [
      DashboardOverviewScreen(
        onNavigateToAttendance: () {
          final p = context.read<AdminProvider>();
          p.navigateToEmployeeManagement(1); // Sub-tab 1: Attendance
        },
        onNavigateToStaff: () {
          final p = context.read<AdminProvider>();
          p.navigateToEmployeeManagement(0); // Sub-tab 0: Staff
        },
        onNavigateToAdvances: () {
          final p = context.read<AdminProvider>();
          p.navigateToEmployeeManagement(2); // Sub-tab 2: Advances
        },
        onNavigateToInventory: () {
          final p = context.read<AdminProvider>();
          p.navigateToInventory();
        },
      ),
      const EmployeeManagementScreen(),
      const InventoryScreen(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AdminProvider>();
    final isLocked = provider.isLocked;
    final currentIndex = provider.mainTabIndex.clamp(0, _screens.length - 1);

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 280),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: isLocked
          ? AdminLockScreen(
              key: const ValueKey('admin_lock_screen'),
              onUnlocked: () {
                // Rebuilds via provider.notifyListeners()
              },
            )
          : Scaffold(
              key: _scaffoldKey,
              body: ProfessionalSlideView(
                index: currentIndex,
                children: _screens,
              ),
              bottomNavigationBar: _buildBottomNav(context, provider, currentIndex),
            ),
    );
  }

  Widget _buildBottomNav(
    BuildContext context,
    AdminProvider provider,
    int currentIndex,
  ) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Color(0xFFF1F5F9), width: 1.2),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x060F172A),
            blurRadius: 10,
            offset: Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              _buildBottomNavItem(
                index: 0,
                currentIndex: currentIndex,
                icon: Icons.home_rounded,
                label: 'Dashboard',
                onTap: () => provider.setMainTabIndex(0),
              ),
              _buildBottomNavItem(
                index: 1,
                currentIndex: currentIndex,
                icon: Icons.people_alt_rounded,
                label: 'Employees',
                onTap: () => provider.navigateToEmployeeManagement(),
              ),
              _buildBottomNavItem(
                index: 2,
                currentIndex: currentIndex,
                icon: Icons.inventory_2_rounded,
                label: 'Stock Management',
                onTap: () => provider.navigateToInventory(),
              ),
              _buildBottomNavItem(
                index: 3,
                currentIndex: currentIndex,
                icon: Icons.settings_rounded,
                label: 'Settings',
                onTap: () => _showSettingsBottomSheet(context, provider),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showEditCompanyProfileDialog(BuildContext context, AdminProvider provider) {
    final nameCtrl = TextEditingController(text: provider.companyName);
    final addressCtrl = TextEditingController(text: provider.companyAddress);

    showDialog(
      context: context,
      builder: (dlgCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.business_rounded, color: Color(0xFF0284C7)),
            SizedBox(width: 8),
            Text('Organization Profile', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Customize the business letterhead used on all PDF salary slips, advance receipts, and stock reports.',
              style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Company / Business Name',
                hintText: 'e.g. Acme Enterprise Ltd',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: addressCtrl,
              decoration: const InputDecoration(
                labelText: 'Branch / Address Subtitle',
                hintText: 'e.g. Corporate HQ • Mumbai',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dlgCtx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0284C7),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () async {
              await provider.updateCompanyProfile(
                name: nameCtrl.text,
                address: addressCtrl.text,
              );
              if (context.mounted) {
                Navigator.pop(dlgCtx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Organization profile updated! New letterhead will be used on all PDF exports.'),
                    backgroundColor: Color(0xFF16A34A),
                  ),
                );
              }
            },
            child: const Text('Save Profile'),
          ),
        ],
      ),
    );
  }

  void _showSettingsBottomSheet(BuildContext context, AdminProvider provider) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Settings & Administration',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: const Icon(Icons.business_rounded, color: Color(0xFF0284C7)),
                  title: const Text('Organization Profile & Letterhead'),
                  subtitle: Text(
                    '${provider.companyName} • ${provider.companyAddress}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _showEditCompanyProfileDialog(context, provider);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.qr_code_scanner_rounded, color: Color(0xFF8B5CF6)),
                  title: const Text('Launch QR Attendance Kiosk'),
                  subtitle: const Text(
                    'Staff self punch-in station terminal',
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    showQrAttendanceKioskSheet(context, provider);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.password_rounded,
                      color: Color(0xFF2563EB)),
                  title: const Text('Change Security PIN'),
                  onTap: () {
                    Navigator.pop(ctx);
                    showChangePinSheet(context, provider);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.fingerprint_rounded,
                      color: Color(0xFF10B981)),
                  title: const Text('Biometric Authentication'),
                  subtitle: Text(
                    provider.isBiometricsEnabled
                        ? 'Enabled (Fingerprint / Face ID)'
                        : 'Disabled',
                    style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                  trailing: Switch(
                    value: provider.isBiometricsEnabled,
                    onChanged: (val) async {
                      await provider.setBiometricsEnabled(val);
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.lock_outline_rounded,
                      color: Color(0xFF64748B)),
                  title: const Text('Lock Console'),
                  onTap: () {
                    Navigator.pop(ctx);
                    provider.lockApp();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.delete_sweep_rounded,
                      color: AppTheme.danger),
                  title: const Text('Clear All Data',
                      style: TextStyle(
                          color: AppTheme.danger, fontWeight: FontWeight.w700)),
                  subtitle: const Text(
                      'Purge all cloud and offline records to start fresh (Default PIN: 1234)',
                      style:
                          TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
                  onTap: () {
                    Navigator.pop(ctx);
                    showClearAllDataDialog(context, provider);
                  },
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF10B981),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Text(
                                'Offline Cache Active',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'v2.4.0 Enterprise',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF2563EB),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '${provider.totalEmployeesCount} Staff • ${provider.totalInventoryItemsCount} Items • ${provider.advances.length} Khata records synced',
                          style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildBottomNavItem({
    required int index,
    required int currentIndex,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final isSelected = currentIndex == index;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: isSelected
                      ? const Color(0xFF2563EB)
                      : const Color(0xFF94A3B8),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                    color: isSelected
                        ? const Color(0xFF2563EB)
                        : const Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 2),
                Container(
                  width: 18,
                  height: 2,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFF2563EB)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
