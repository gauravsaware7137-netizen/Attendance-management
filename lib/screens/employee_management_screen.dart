import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/admin_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/enroll_employee_sheet.dart';
import '../widgets/give_advance_sheet.dart';
import '../widgets/monthly_attendance_export_dialog.dart';
import '../widgets/notifications_bottom_sheet.dart';
import '../widgets/qr_attendance_kiosk_sheet.dart';
import 'advance_payments_screen.dart';
import 'daily_attendance_screen.dart';
import 'employee_enrollment_screen.dart';
import 'reports_analytics_screen.dart';

/// Unified Employee Management hub consolidating all staff-related operations:
/// 1. Staff Directory & Enrollment
/// 2. Daily Attendance & Status Marking
/// 3. Salary Advances & Khata Ledger
/// 4. Reports & Analytics
class EmployeeManagementScreen extends StatefulWidget {
  final int initialSubTab;
  const EmployeeManagementScreen({super.key, this.initialSubTab = 0});

  @override
  State<EmployeeManagementScreen> createState() =>
      _EmployeeManagementScreenState();
}

class _EmployeeManagementScreenState extends State<EmployeeManagementScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    final providerSubTab =
        context.read<AdminProvider>().employeeSubTabIndex.clamp(0, 3);
    _tabController = TabController(
      length: 4,
      vsync: this,
      initialIndex: widget.initialSubTab != 0
          ? widget.initialSubTab.clamp(0, 3)
          : providerSubTab,
    );
    _tabController.addListener(_onTabChanged);
  }

  void _onTabChanged() {
    if (_tabController.indexIsChanging) return;
    setState(() {}); // Rebuild contextual AppBar actions
    final provider = context.read<AdminProvider>();
    if (provider.employeeSubTabIndex != _tabController.index) {
      provider.setEmployeeSubTabIndex(_tabController.index);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final providerSubTab =
        context.watch<AdminProvider>().employeeSubTabIndex.clamp(0, 3);
    if (_tabController.index != providerSubTab &&
        !_tabController.indexIsChanging) {
      _tabController.animateTo(providerSubTab);
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _handleMarkAllPresent(
      BuildContext context, AdminProvider provider) async {
    final total = provider.totalEmployeesCount;
    if (total == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No staff enrolled yet.')),
      );
      return;
    }
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Mark All Present'),
        content: Text('Mark all $total staff members as Present for today?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Confirm')),
        ],
      ),
    );
    if (confirm == true) {
      await provider.markAllPresent();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('All staff marked as Present'),
            backgroundColor: AppTheme.success,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AdminProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Column(
          children: [
            // 1. Top Header (Identical to Dashboard: Title, Contextual Action, Bell)
            _buildTopHeader(context, provider),

            // 2. Segmented Sub-Tab Switcher
            Container(
              margin: const EdgeInsets.fromLTRB(16, 2, 16, 6),
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: const Color(0xFFE2E8F0)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x030F172A),
                    blurRadius: 5,
                    offset: Offset(0, 1.5),
                  ),
                ],
              ),
              child: TabBar(
                controller: _tabController,
                isScrollable: true,
                physics: const BouncingScrollPhysics(),
                tabAlignment: TabAlignment.start,
                labelPadding: const EdgeInsets.symmetric(horizontal: 10),
                labelColor: Colors.white,
                unselectedLabelColor: const Color(0xFF64748B),
                indicator: BoxDecoration(
                  color: const Color(0xFF2563EB),
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF2563EB).withValues(alpha: 0.25),
                      blurRadius: 5,
                      offset: const Offset(0, 1.5),
                    ),
                  ],
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                labelStyle: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
                unselectedLabelStyle: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
                tabs: const [
                  Tab(
                    height: 32,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.people_alt_rounded, size: 14),
                        SizedBox(width: 5),
                        Text('Staff'),
                      ],
                    ),
                  ),
                  Tab(
                    height: 32,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.fact_check_rounded, size: 14),
                        SizedBox(width: 5),
                        Text('Attendance'),
                      ],
                    ),
                  ),
                  Tab(
                    height: 32,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.payments_rounded, size: 14),
                        SizedBox(width: 5),
                        Text('Salary & Advances'),
                      ],
                    ),
                  ),
                  Tab(
                    height: 32,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.bar_chart_rounded, size: 14),
                        SizedBox(width: 5),
                        Text('Reports'),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // 3. Tab Views
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: const [
                  // Sub-Tab 0: Staff Directory & Enrollment
                  EmployeeEnrollmentScreen(showAppBar: false),

                  // Sub-Tab 1: Daily Attendance & Status Marking
                  DailyAttendanceScreen(showAppBar: false),

                  // Sub-Tab 2: Salary Advances & Khata
                  AdvancePaymentsScreen(showAppBar: false),

                  // Sub-Tab 3: Attendance Reports & Analytics
                  ReportsAnalyticsScreen(showAppBar: false),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopHeader(BuildContext context, AdminProvider provider) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 600;
        if (isNarrow) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Top Corner Header: Prominently displays "Employee Management" with executive badge & Notification Bell
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(5.5),
                              margin: const EdgeInsets.only(right: 8),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEFF6FF),
                                borderRadius: BorderRadius.circular(8),
                                border:
                                    Border.all(color: const Color(0xFFDBEAFE)),
                              ),
                              child: const Icon(
                                Icons.badge_rounded,
                                size: 18,
                                color: Color(0xFF2563EB),
                              ),
                            ),
                            const Text(
                              'Employee Management',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _buildNotificationBell(context, provider),
                  ],
                ),
                const SizedBox(height: 8),

                // Contextual Actions Bar (Enroll Staff, QR Kiosk, Download CSV, Mark All, Give Advance)
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    _buildContextualActions(context, provider),
                  ],
                ),
              ],
            ),
          );
        }

        // Wide Tablet / Desktop layout: Single row
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(5.5),
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFDBEAFE)),
                ),
                child: const Icon(
                  Icons.badge_rounded,
                  size: 18,
                  color: Color(0xFF2563EB),
                ),
              ),
              const Text(
                'Employee Management',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                  color: Color(0xFF0F172A),
                ),
              ),
              const Spacer(),
              _buildContextualActions(context, provider),
              const SizedBox(width: 8),
              _buildNotificationBell(context, provider),
            ],
          ),
        );
      },
    );
  }

  Widget _buildNotificationBell(BuildContext context, AdminProvider provider) {
    final alertCount = provider.totalAlertsCount;
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x060F172A),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          IconButton(
            padding: EdgeInsets.zero,
            icon: const Icon(
              Icons.notifications_none_rounded,
              color: Color(0xFF0F172A),
              size: 19,
            ),
            tooltip: alertCount > 0
                ? '$alertCount Alert${alertCount == 1 ? '' : 's'}'
                : 'No new notifications',
            onPressed: () => showNotificationsSheet(context, provider),
          ),
          if (alertCount > 0)
            Positioned(
              top: 5,
              right: 5,
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: const BoxDecoration(
                  color: Color(0xFFEF4444),
                  shape: BoxShape.circle,
                ),
                constraints: const BoxConstraints(
                  minWidth: 13,
                  minHeight: 13,
                ),
                child: Text(
                  '$alertCount',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 8,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildContextualActions(BuildContext context, AdminProvider provider) {
    switch (_tabController.index) {
      case 0:
        // Staff sub-tab: prominent Enroll Staff button in the top header
        return ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF2563EB),
            foregroundColor: Colors.white,
            elevation: 1,
            shadowColor: const Color(0xFF2563EB).withValues(alpha: 0.3),
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            minimumSize: const Size(0, 36),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          onPressed: () => showEnrollEmployeeDialog(context, provider),
          icon: const Icon(Icons.person_add_rounded, size: 16),
          label: const Text(
            'Enroll Staff',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
            ),
          ),
        );
      case 1:
        // Attendance tab actions
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFE2E8F0)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x060F172A),
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: IconButton(
                padding: EdgeInsets.zero,
                icon: const Icon(Icons.qr_code_scanner_rounded,
                    color: Color(0xFF2563EB), size: 18),
                tooltip: 'QR Attendance Kiosk',
                onPressed: () => showQrAttendanceKioskSheet(context, provider),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFE2E8F0)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x060F172A),
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: IconButton(
                padding: EdgeInsets.zero,
                icon: const Icon(Icons.file_download_outlined,
                    color: Color(0xFF2563EB), size: 18),
                tooltip: 'Download Monthly Attendance (CSV / Excel)',
                onPressed: () => showMonthlyAttendanceExportSheet(
                  context,
                  provider,
                  selectedMonth: provider.selectedDate,
                ),
              ),
            ),
            const SizedBox(width: 6),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
                elevation: 1,
                shadowColor: const Color(0xFF2563EB).withValues(alpha: 0.3),
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                minimumSize: const Size(0, 36),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () => _handleMarkAllPresent(context, provider),
              icon: const Icon(Icons.done_all_rounded, size: 16),
              label: const Text(
                'Mark All',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                ),
              ),
            ),
          ],
        );
      case 2:
        // Salary & Advances tab actions
        return Tooltip(
          message: 'Give Advance',
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              foregroundColor: Colors.white,
              elevation: 1,
              shadowColor: const Color(0xFF2563EB).withValues(alpha: 0.3),
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              minimumSize: const Size(0, 36),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => showGiveAdvanceDialog(context, provider),
            icon: const Icon(Icons.add_rounded, size: 16),
            label: const Text(
              'Give Advance',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
              ),
            ),
          ),
        );
      case 3:
      default:
        // Reports tab actions
        return Tooltip(
          message: 'Export Payroll Report',
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              foregroundColor: Colors.white,
              elevation: 1,
              shadowColor: const Color(0xFF2563EB).withValues(alpha: 0.3),
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              minimumSize: const Size(0, 36),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => showExportPayrollSheet(context, provider),
            icon: const Icon(Icons.file_download_outlined, size: 16),
            label: const Text(
              'Export',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
              ),
            ),
          ),
        );
    }
  }
}
