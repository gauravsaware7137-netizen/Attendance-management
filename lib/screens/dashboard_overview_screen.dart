import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/attendance_record.dart';
import '../models/inventory_item.dart';
import '../providers/admin_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/enroll_employee_sheet.dart';
import '../widgets/notifications_bottom_sheet.dart';
import 'admin_lock_screen.dart';

class DashboardOverviewScreen extends StatefulWidget {
  final VoidCallback onNavigateToAttendance;
  final VoidCallback? onNavigateToStaff;
  final VoidCallback? onNavigateToAdvances;
  final VoidCallback? onNavigateToInventory;

  const DashboardOverviewScreen({
    super.key,
    required this.onNavigateToAttendance,
    this.onNavigateToStaff,
    this.onNavigateToAdvances,
    this.onNavigateToInventory,
  });

  @override
  State<DashboardOverviewScreen> createState() =>
      _DashboardOverviewScreenState();
}

class _DashboardOverviewScreenState extends State<DashboardOverviewScreen> {
  String _employeeFilter = 'This Month';
  String _inventoryFilter = 'This Month';

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AdminProvider>();

    final totalEmployees = provider.totalEmployeesCount;
    final activeEmployees = provider.presentCount;
    final totalInventory = provider.totalInventoryItemsCount;
    final lowStock = provider.lowStockItemsCount;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Top Header (Fixed properly at the top - never scrolls up or moves on refresh)
            _buildTopHeader(context, provider),

            // 2. Scrollable & Refreshable Content Area
            Expanded(
              child: RefreshIndicator(
                color: const Color(0xFF2563EB),
                backgroundColor: Colors.white,
                displacement: 20,
                onRefresh: () async {
                  HapticFeedback.lightImpact();
                  await provider.refreshDashboard();
                },
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (provider.isAttendancePendingToday) ...[
                        const SizedBox(height: 6),
                        _buildAttendanceReminderBanner(context, provider),
                      ],

                      const SizedBox(height: 6),

                      // Quick Action: Enroll Staff Button
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: SizedBox(
                    width: double.infinity,
                    height: 42,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2563EB),
                        foregroundColor: Colors.white,
                        elevation: 1,
                        shadowColor:
                            const Color(0xFF2563EB).withValues(alpha: 0.3),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () =>
                          showEnrollEmployeeDialog(context, provider),
                      icon: const Icon(Icons.person_add_rounded, size: 18),
                      label: const Text(
                        'Enroll Staff',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 14),

                // 3. 4-Card Business KPI Grid (2x2)
                _buildKpiGrid(
                  context,
                  totalEmployees: totalEmployees,
                  activeEmployees: activeEmployees,
                  totalInventory: totalInventory,
                  lowStock: lowStock,
                ),

                const SizedBox(height: 14),

                // 4. Employee Overview (Dual Bar Chart)
                _buildEmployeeOverviewCard(
                  totalEmployees: totalEmployees,
                  activeEmployees: activeEmployees,
                ),

                const SizedBox(height: 14),

                // 5. Inventory Overview (Donut Chart)
                _buildInventoryOverviewCard(provider: provider),

                const SizedBox(height: 14),

                // 6. Recent Employees & Recent Activity (Side-by-side)
                _buildRecentSection(context, provider),

                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    ],
  ),
),
);
  }

  // ---------------------------------------------------------------------------
  // Daily Attendance Reminder Banner
  // ---------------------------------------------------------------------------
  Widget _buildAttendanceReminderBanner(
      BuildContext context, AdminProvider provider) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: const Color(0xFFEFF6FF),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFBFDBFE)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x040F172A),
              blurRadius: 6,
              offset: Offset(0, 1.5),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: const Color(0xFF2563EB),
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Icon(
                Icons.event_available_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 11),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Daily Attendance Reminder',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1E3A8A),
                      letterSpacing: -0.2,
                    ),
                  ),
                  SizedBox(height: 1.5),
                  Text(
                    "Please check and mark today's employee attendance.",
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF475569),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
                elevation: 0,
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                minimumSize: const Size(0, 32),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: widget.onNavigateToAttendance,
              child: const Text(
                'Check Now',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 1. Top Header
  // ---------------------------------------------------------------------------
  Widget _buildTopHeader(BuildContext context, AdminProvider provider) {
    return Container(
      color: const Color(0xFFF8FAFC),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Dashboard',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
                color: Color(0xFF0F172A),
              ),
            ),
          ),
          const SizedBox(width: 8),

          // Notification Bell with Badge (dynamic alerts)
          Builder(builder: (context) {
            final alertCount = provider.totalAlertsCount;
            return Tooltip(
              message: alertCount > 0
                  ? '$alertCount Alert${alertCount == 1 ? '' : 's'}'
                  : 'No new notifications',
              child: InkWell(
                borderRadius: BorderRadius.circular(19),
                onTap: () => showNotificationsSheet(context, provider),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 38,
                      height: 38,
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
                      child: const Icon(
                        Icons.notifications_none_rounded,
                        color: Color(0xFF0F172A),
                        size: 20,
                      ),
                    ),
                    if (alertCount > 0)
                      Positioned(
                        top: -2,
                        right: -2,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: Color(0xFFEF4444),
                            shape: BoxShape.circle,
                          ),
                          constraints:
                              const BoxConstraints(minWidth: 16, minHeight: 16),
                          child: Center(
                            child: Text(
                              alertCount > 9 ? '9+' : '$alertCount',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(width: 4),

          // 3-dots Settings Popup Menu Button
          PopupMenuButton<String>(
            tooltip: 'Admin Settings',
            icon: const Icon(
              Icons.more_vert_rounded,
              color: Color(0xFF64748B),
              size: 20,
            ),
            offset: const Offset(0, 45),
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            onSelected: (val) {
              if (val == 'lock') {
                provider.lockApp();
              } else if (val == 'enroll') {
                showEnrollEmployeeDialog(context, provider);
              } else if (val == 'change_pin') {
                showChangePinSheet(context, provider);
              } else if (val == 'clear_data') {
                _confirmClearAllData(context, provider);
              }
            },
            itemBuilder: (ctx) => const [
              PopupMenuItem(
                value: 'lock',
                child: Row(
                  children: [
                    Icon(Icons.lock_outline_rounded, size: 18),
                    SizedBox(width: 10),
                    Text('Lock App', style: TextStyle(fontSize: 13)),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'enroll',
                child: Row(
                  children: [
                    Icon(Icons.person_add_rounded, size: 18),
                    SizedBox(width: 10),
                    Text('Enroll Staff', style: TextStyle(fontSize: 13)),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'change_pin',
                child: Row(
                  children: [
                    Icon(Icons.password_rounded, size: 18),
                    SizedBox(width: 10),
                    Text('Change PIN', style: TextStyle(fontSize: 13)),
                  ],
                ),
              ),
              PopupMenuDivider(),
              PopupMenuItem(
                value: 'clear_data',
                child: Row(
                  children: [
                    Icon(Icons.delete_sweep_rounded,
                        size: 18, color: AppTheme.danger),
                    SizedBox(width: 10),
                    Text('Clear All Data',
                        style:
                            TextStyle(fontSize: 13, color: AppTheme.danger)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 2. 4-Card Business KPI Grid (2x2)
  // ---------------------------------------------------------------------------
  Widget _buildKpiGrid(
    BuildContext context, {
    required int totalEmployees,
    required int activeEmployees,
    required int totalInventory,
    required int lowStock,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _buildKpiCard(
                  icon: Icons.people_alt_rounded,
                  iconColor: const Color(0xFF2563EB),
                  iconBg: const Color(0xFFEFF6FF),
                  title: 'Total Employees',
                  value: '$totalEmployees',
                  trendText: totalEmployees > 0 ? '$totalEmployees Staff' : null,
                  trendColor: const Color(0xFF2563EB),
                  onTap: widget.onNavigateToStaff ??
                      widget.onNavigateToAttendance,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildKpiCard(
                  icon: Icons.person_add_alt_1_rounded,
                  iconColor: const Color(0xFF10B981),
                  iconBg: const Color(0xFFECFDF5),
                  title: 'Active Employees',
                  value: '$activeEmployees',
                  trendText: totalEmployees > 0
                      ? '${((activeEmployees / totalEmployees) * 100).toStringAsFixed(0)}%'
                      : null,
                  trendColor: const Color(0xFF10B981),
                  onTap: widget.onNavigateToAttendance,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildKpiCard(
                  icon: Icons.inventory_2_rounded,
                  iconColor: const Color(0xFFF59E0B),
                  iconBg: const Color(0xFFFFFBEB),
                  title: 'Total Stock Items',
                  value: '$totalInventory',
                  trendText: totalInventory > 0 ? '$totalInventory Items' : null,
                  trendColor: const Color(0xFFF59E0B),
                  onTap: widget.onNavigateToInventory ?? () {},
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildKpiCard(
                  icon: Icons.all_inbox_rounded,
                  iconColor: const Color(0xFF8B5CF6),
                  iconBg: const Color(0xFFF5F3FF),
                  title: 'Low Stock Items',
                  value: '$lowStock',
                  trendText: lowStock > 0
                      ? '$lowStock Alert'
                      : (totalInventory > 0 ? 'Healthy' : null),
                  trendColor: lowStock > 0
                      ? const Color(0xFFEF4444)
                      : const Color(0xFF10B981),
                  onTap: widget.onNavigateToInventory ?? () {},
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildKpiCard({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    required String value,
    String? trendText,
    Color? trendColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFF1F5F9), width: 1.2),
          boxShadow: const [
            BoxShadow(
              color: Color(0x060F172A),
              blurRadius: 10,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top: Icon + Chevron
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: iconColor, size: 20),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: Color(0xFF94A3B8),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Title
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF475569),
              ),
            ),
            const SizedBox(height: 3),
            // Value + Trend Pill
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.3,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  if (trendText != null && trendColor != null) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 5, vertical: 1.5),
                      decoration: BoxDecoration(
                        color: trendColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        trendText,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: trendColor,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 4. Employee Overview (Dual Bar Chart)
  // ---------------------------------------------------------------------------
  Widget _buildEmployeeOverviewCard({
    required int totalEmployees,
    required int activeEmployees,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF1F5F9), width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x060F172A),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: const [
                    Icon(
                      Icons.bar_chart_rounded,
                      color: Color(0xFF2563EB),
                      size: 20,
                    ),
                    SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Employee Overview',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _buildDropdownPill(
                value: _employeeFilter,
                onChanged: (val) => setState(() => _employeeFilter = val),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Sub-legend
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                _buildLegendDot(const Color(0xFF2563EB), 'Total Employees'),
                const SizedBox(width: 14),
                _buildLegendDot(const Color(0xFF8B5CF6), 'Active Employees'),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Dual Bar Chart Area
          if (totalEmployees == 0)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.bar_chart_rounded,
                      size: 32,
                      color: Color(0xFFCBD5E1),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'No attendance data recorded yet',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Overview will update as employees mark attendance',
                      style: TextStyle(
                        fontSize: 10.5,
                        color: Color(0xFF94A3B8),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            _buildDualBarChart(totalEmployees, activeEmployees),
        ],
      ),
    );
  }

  Widget _buildDualBarChart(int totalEmployees, int activeEmployees) {
    final now = DateTime.now();
    const monthNames = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    final months = List.generate(5, (i) {
      final m = ((now.month - (4 - i) - 1) % 12 + 12) % 12;
      return monthNames[m];
    });

    final totalData = [0.0, 0.0, 0.0, 0.0, totalEmployees.toDouble()];
    final activeData = [0.0, 0.0, 0.0, 0.0, activeEmployees.toDouble()];

    final maxVal = math.max(10.0, (totalEmployees * 1.25).ceilToDouble());
    final step = (maxVal / 5).ceil();
    final yLabels = List.generate(6, (i) => '${(5 - i) * step}');

    return SizedBox(
      height: 140,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // Y-Axis labels
          Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: yLabels
                .map((lbl) => Text(lbl,
                    style: const TextStyle(
                        fontSize: 9.5, color: Color(0xFF94A3B8))))
                .toList(),
          ),
          const SizedBox(width: 8),

          // Bars container with subtle horizontal lines
          Expanded(
            child: Stack(
              children: [
                // Horizontal gridlines
                Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(
                    6,
                    (_) => Container(
                      height: 1,
                      color: const Color(0xFFF1F5F9),
                    ),
                  ),
                ),
                // Monthly Bars
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: List.generate(5, (index) {
                    final tH = (totalData[index] / (step * 5.0)) * 110;
                    final aH = (activeData[index] / (step * 5.0)) * 110;

                    return Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            // Total Employees Bar (Blue)
                            Container(
                              width: 11,
                              height: math.max(tH, 0),
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color(0xFF3B82F6),
                                    Color(0xFF2563EB)
                                  ],
                                ),
                                borderRadius: BorderRadius.vertical(
                                  top: Radius.circular(3),
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            // Active Employees Bar (Purple)
                            Container(
                              width: 11,
                              height: math.max(aH, 0),
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color(0xFFA78BFA),
                                    Color(0xFF8B5CF6)
                                  ],
                                ),
                                borderRadius: BorderRadius.vertical(
                                  top: Radius.circular(3),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          months[index],
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    );
                  }),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 5. Inventory Overview (Donut Chart)
  // ---------------------------------------------------------------------------
  Widget _buildInventoryOverviewCard({required AdminProvider provider}) {
    final totalInventory = provider.totalInventoryItemsCount;
    final inStockCount = provider.inventoryItems
        .where((i) => !i.isLowStock && !i.isOutOfStock)
        .length;
    final lowStockCount =
        provider.inventoryItems.where((i) => i.isLowStock).length;
    final outOfStockCount =
        provider.inventoryItems.where((i) => i.isOutOfStock).length;

    final inStockPct =
        totalInventory > 0 ? (inStockCount / totalInventory) : 0.0;
    final lowStockPct =
        totalInventory > 0 ? (lowStockCount / totalInventory) : 0.0;
    final outOfStockPct =
        totalInventory > 0 ? (outOfStockCount / totalInventory) : 0.0;

    final inStockStr =
        totalInventory > 0 ? '${(inStockPct * 100).toStringAsFixed(0)}%' : '0%';
    final lowStockStr =
        totalInventory > 0 ? '${(lowStockPct * 100).toStringAsFixed(0)}%' : '0%';
    final outOfStockStr =
        totalInventory > 0 ? '${(outOfStockPct * 100).toStringAsFixed(0)}%' : '0%';

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF1F5F9), width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x060F172A),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: const [
                    Icon(
                      Icons.all_inbox_rounded,
                      color: Color(0xFF4F46E5),
                      size: 20,
                    ),
                    SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Stock Management Overview',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _buildDropdownPill(
                value: _inventoryFilter,
                onChanged: (val) => setState(() => _inventoryFilter = val),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Donut Chart + Legend
          Row(
            children: [
              // Donut Chart Container
              SizedBox(
                width: 110,
                height: 110,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CustomPaint(
                      size: const Size(110, 110),
                      painter: _InventoryDonutPainter(
                        inStockPct: inStockPct,
                        lowStockPct: lowStockPct,
                        outOfStockPct: outOfStockPct,
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$totalInventory',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.3,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        const Text(
                          'Total Items',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),

              // Breakdown Legend Rows
              Expanded(
                child: Column(
                  children: [
                    _buildDonutLegendRow(
                      color: const Color(0xFF2563EB),
                      label: 'In Stock',
                      percentage: inStockStr,
                    ),
                    const SizedBox(height: 8),
                    _buildDonutLegendRow(
                      color: const Color(0xFFF59E0B),
                      label: 'Low Stock',
                      percentage: lowStockStr,
                    ),
                    const SizedBox(height: 8),
                    _buildDonutLegendRow(
                      color: const Color(0xFF8B5CF6),
                      label: 'Out of Stock',
                      percentage: outOfStockStr,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDonutLegendRow({
    required Color color,
    required String label,
    required String percentage,
  }) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Color(0xFF475569),
            ),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          percentage,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0F172A),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // 6. Recent Employees & Recent Activity (Side-by-side)
  // ---------------------------------------------------------------------------
  Widget _buildRecentSection(BuildContext context, AdminProvider provider) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 420;
        if (isNarrow) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                _buildRecentEmployeesCard(context, provider),
                const SizedBox(height: 12),
                _buildRecentActivityCard(context, provider),
              ],
            ),
          );
        }
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _buildRecentEmployeesCard(context, provider)),
              const SizedBox(width: 12),
              Expanded(child: _buildRecentActivityCard(context, provider)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRecentEmployeesCard(
      BuildContext context, AdminProvider provider) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF1F5F9), width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x060F172A),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Icon + Title + View All
          Row(
            children: [
              const Icon(
                Icons.people_alt_rounded,
                color: Color(0xFF2563EB),
                size: 15,
              ),
              const SizedBox(width: 5),
              const Expanded(
                child: Text(
                  'Recent Employees',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ),
              InkWell(
                onTap: widget.onNavigateToStaff ??
                    widget.onNavigateToAttendance,
                child: const Text(
                  'View All →',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2563EB),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          if (provider.employees.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 22),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.people_outline_rounded,
                      size: 22,
                      color: Color(0xFFCBD5E1),
                    ),
                    SizedBox(height: 5),
                    Text(
                      'No employees yet',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            ...provider.employees.reversed.take(3).map((emp) {
              final rec = provider.getRecordForEmployee(emp.id);
              final isPresent = rec?.status == AttendanceStatus.present ||
                  rec?.status == AttendanceStatus.late ||
                  rec?.status == AttendanceStatus.halfDay;
              final dept = emp.department.isNotEmpty
                  ? emp.department
                  : (emp.designation.isNotEmpty ? emp.designation : 'Staff');
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _buildRecentEmpRow(
                  emp.avatarInitials,
                  emp.name,
                  dept,
                  isPresent,
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildRecentEmpRow(
      String initials, String name, String dept, bool isPresent) {
    return Row(
      children: [
        CircleAvatar(
          radius: 12,
          backgroundColor: const Color(0xFFEFF6FF),
          child: Text(
            initials,
            style: const TextStyle(
              fontSize: 8.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFF2563EB),
            ),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                ),
              ),
              Text(
                dept,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 9,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
          decoration: BoxDecoration(
            color: isPresent
                ? const Color(0xFFECFDF5)
                : const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            isPresent ? 'Active' : 'Offline',
            style: TextStyle(
              fontSize: 8.5,
              fontWeight: FontWeight.w700,
              color: isPresent
                  ? const Color(0xFF10B981)
                  : const Color(0xFF64748B),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRecentActivityCard(
      BuildContext context, AdminProvider provider) {
    final transactions = provider.inventoryTransactions;
    final items = provider.inventoryItems;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF1F5F9), width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x060F172A),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Icon + Title + View All
          Row(
            children: [
              const Icon(
                Icons.all_inbox_rounded,
                color: Color(0xFF6366F1),
                size: 15,
              ),
              const SizedBox(width: 5),
              const Expanded(
                child: Text(
                  'Recent Activity',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ),
              InkWell(
                onTap: widget.onNavigateToInventory ?? () {},
                child: const Text(
                  'View All →',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2563EB),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          if (transactions.isEmpty && items.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 22),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.inbox_outlined,
                      size: 22,
                      color: Color(0xFFCBD5E1),
                    ),
                    SizedBox(height: 5),
                    Text(
                      'No recent activity',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else if (transactions.isNotEmpty)
            ...transactions.reversed.take(3).map((tx) {
              final isRestock = tx.type == InventoryTransactionType.restock ||
                  tx.type == InventoryTransactionType.returnItem;
              final tag = tx.type == InventoryTransactionType.restock
                  ? 'Restocked'
                  : (tx.type == InventoryTransactionType.issue
                      ? 'Issued'
                      : (tx.type == InventoryTransactionType.returnItem
                          ? 'Returned'
                          : 'Updated'));
              final tagColor = isRestock
                  ? const Color(0xFF10B981)
                  : const Color(0xFFEF4444);
              final tagBg = isRestock
                  ? const Color(0xFFECFDF5)
                  : const Color(0xFFFEF2F2);
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _buildActivityRow(
                  Icons.swap_horiz_rounded,
                  tx.itemName,
                  tag,
                  tagColor,
                  tagBg,
                  '${tx.quantity} pcs',
                ),
              );
            })
          else
            ...items.reversed.take(3).map((item) {
              final isLow = item.isLowStock || item.isOutOfStock;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _buildActivityRow(
                  Icons.inventory_2_outlined,
                  item.name,
                  isLow ? 'Low Stock' : 'In Stock',
                  isLow ? const Color(0xFFEF4444) : const Color(0xFF10B981),
                  isLow ? const Color(0xFFFEF2F2) : const Color(0xFFECFDF5),
                  'Qty: ${item.quantity}',
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildActivityRow(
    IconData icon,
    String name,
    String tag,
    Color tagColor,
    Color tagBg,
    String time,
  ) {
    return Row(
      children: [
        Icon(icon, size: 13, color: const Color(0xFF0F172A)),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0F172A),
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
          decoration: BoxDecoration(
            color: tagBg,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            tag,
            style: TextStyle(
              fontSize: 8,
              fontWeight: FontWeight.w700,
              color: tagColor,
            ),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          time,
          style: const TextStyle(
            fontSize: 8.5,
            color: Color(0xFF94A3B8),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------
  Widget _buildDropdownPill({
    required String value,
    required ValueChanged<String> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF475569),
            ),
          ),
          const SizedBox(width: 2),
          const Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 14,
            color: Color(0xFF64748B),
          ),
        ],
      ),
    );
  }

  Widget _buildLegendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: Color(0xFF475569),
          ),
        ),
      ],
    );
  }

  void _confirmClearAllData(BuildContext context, AdminProvider provider) {
    showClearAllDataDialog(context, provider);
  }
}

// -----------------------------------------------------------------------------
// Donut Painter
// -----------------------------------------------------------------------------
class _InventoryDonutPainter extends CustomPainter {
  final double inStockPct;
  final double lowStockPct;
  final double outOfStockPct;

  _InventoryDonutPainter({
    required this.inStockPct,
    required this.lowStockPct,
    required this.outOfStockPct,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - 24) / 2;
    const strokeWidth = 14.0;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Background circular track
    final paintTrack = Paint()
      ..color = const Color(0xFFF1F5F9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, paintTrack);

    if (inStockPct <= 0 && lowStockPct <= 0 && outOfStockPct <= 0) return;

    var startAngle = -math.pi / 2;
    const gap = 0.05;

    final paintInStock = Paint()
      ..color = const Color(0xFF2563EB)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final paintLowStock = Paint()
      ..color = const Color(0xFFF59E0B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final paintOutOfStock = Paint()
      ..color = const Color(0xFF8B5CF6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final sweepInStock = (2 * math.pi * inStockPct) - gap;
    final sweepLowStock = (2 * math.pi * lowStockPct) - gap;
    final sweepOutOfStock = (2 * math.pi * outOfStockPct) - gap;

    if (sweepInStock > 0) {
      canvas.drawArc(rect, startAngle, sweepInStock, false, paintInStock);
      startAngle += sweepInStock + gap;
    }
    if (sweepLowStock > 0) {
      canvas.drawArc(rect, startAngle, sweepLowStock, false, paintLowStock);
      startAngle += sweepLowStock + gap;
    }
    if (sweepOutOfStock > 0) {
      canvas.drawArc(rect, startAngle, sweepOutOfStock, false, paintOutOfStock);
    }
  }

  @override
  bool shouldRepaint(covariant _InventoryDonutPainter oldDelegate) =>
      oldDelegate.inStockPct != inStockPct ||
      oldDelegate.lowStockPct != lowStockPct ||
      oldDelegate.outOfStockPct != outOfStockPct;
}

// -----------------------------------------------------------------------------
// Clear All Data Dialog
// -----------------------------------------------------------------------------
void showClearAllDataDialog(BuildContext context, AdminProvider provider) {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => _ClearDataPinDialog(
      provider: provider,
      parentContext: context,
    ),
  );
}

class _ClearDataPinDialog extends StatefulWidget {
  final AdminProvider provider;
  final BuildContext parentContext;

  const _ClearDataPinDialog({
    required this.provider,
    required this.parentContext,
  });

  @override
  State<_ClearDataPinDialog> createState() => _ClearDataPinDialogState();
}

class _ClearDataPinDialogState extends State<_ClearDataPinDialog> {
  final TextEditingController _pinController = TextEditingController();
  bool _isObscure = true;
  bool _isProcessing = false;
  String? _errorMessage;

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _handleConfirmWipe() async {
    final enteredPin = _pinController.text.trim();
    if (enteredPin.isEmpty) {
      setState(() => _errorMessage = 'Please enter your 4-digit security PIN.');
      HapticFeedback.heavyImpact();
      return;
    }

    if (!widget.provider.verifyPin(enteredPin)) {
      setState(() {
        _errorMessage = 'Incorrect Security PIN. Data was not cleared.';
        _pinController.clear();
      });
      HapticFeedback.heavyImpact();
      return;
    }

    setState(() {
      _errorMessage = null;
      _isProcessing = true;
    });

    try {
      await widget.provider.clearAllData();
      HapticFeedback.mediumImpact();

      if (mounted) {
        Navigator.pop(context);
      }

      if (widget.parentContext.mounted) {
        ScaffoldMessenger.of(widget.parentContext).showSnackBar(
          const SnackBar(
            content:
                Text('Security PIN verified. All data has been wiped clean.'),
            backgroundColor: AppTheme.danger,
            duration: Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _errorMessage = 'Failed to clear data: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: const [
          Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: AppTheme.danger, size: 24),
              SizedBox(width: 8),
              Text(
                'Security Verification',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textDark,
                ),
              ),
            ],
          ),
          SizedBox(height: 4),
          Text(
            'Enter Admin PIN to Confirm',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter your 4-digit Admin PIN to permanently clear all employees, attendance history, advances, and inventory records.',
              style: TextStyle(fontSize: 12.5, color: AppTheme.textSecondary, height: 1.4),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _pinController,
              keyboardType: TextInputType.number,
              obscureText: _isObscure,
              maxLength: 4,
              autofocus: true,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                letterSpacing: 8,
                color: AppTheme.textDark,
              ),
              textAlign: TextAlign.center,
              decoration: InputDecoration(
                hintText: '••••',
                counterText: '',
                filled: true,
                fillColor: const Color(0xFFF8FAFC),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppTheme.borderSubtle),
                ),
                suffixIcon: IconButton(
                  icon: Icon(
                    _isObscure ? Icons.visibility_off : Icons.visibility,
                    size: 18,
                    color: AppTheme.textMuted,
                  ),
                  onPressed: () => setState(() => _isObscure = !_isObscure),
                ),
              ),
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 8),
              Text(
                _errorMessage!,
                style: const TextStyle(
                  color: AppTheme.danger,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isProcessing ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.danger,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          onPressed: _isProcessing ? null : _handleConfirmWipe,
          child: _isProcessing
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Text('Authorize & Clear Data'),
        ),
      ],
    );
  }
}
