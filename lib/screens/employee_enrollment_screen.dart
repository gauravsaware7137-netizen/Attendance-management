import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/attendance_record.dart';
import '../models/employee.dart';
import '../providers/admin_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/enroll_employee_sheet.dart';
import '../widgets/employee_monthly_attendance_sheet.dart';
import '../widgets/give_advance_sheet.dart';

class EmployeeEnrollmentScreen extends StatefulWidget {
  final bool showAppBar;
  const EmployeeEnrollmentScreen({super.key, this.showAppBar = true});

  @override
  State<EmployeeEnrollmentScreen> createState() =>
      _EmployeeEnrollmentScreenState();
}

class _EmployeeEnrollmentScreenState extends State<EmployeeEnrollmentScreen> {
  late final TextEditingController _searchCtrl;
  String _selectedDepartment = 'All';

  @override
  void initState() {
    super.initState();
    _searchCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AdminProvider>();
    final totalCount = provider.totalEmployeesCount;
    final presentToday = provider.presentCount;
    final totalAdvances = provider.totalOutstandingAdvances;

    // Filter by search query and department
    final employees = _selectedDepartment == 'All'
        ? provider.filteredEmployees
        : provider.filteredEmployees.where((emp) {
            return emp.department.toLowerCase() == _selectedDepartment.toLowerCase();
          }).toList();

    // Memoized unique departments list
    final departments = provider.departments;

    int lateAndLeaveCount = 0;
    try {
      lateAndLeaveCount = provider.lateCount + provider.onLeaveCount;
    } catch (_) {
      lateAndLeaveCount = 0;
    }

    final content = totalCount == 0
        ? Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              physics: const BouncingScrollPhysics(),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Icon(
                      Icons.people_alt_rounded,
                      size: 34,
                      color: Color(0xFF2563EB),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'No Staff Enrolled',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Add your first team member to start managing attendance.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      foregroundColor: Colors.white,
                      elevation: 1,
                      shadowColor:
                          const Color(0xFF2563EB).withValues(alpha: 0.3),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 22, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => showEnrollEmployeeDialog(context, provider),
                    icon: const Icon(Icons.person_add_rounded, size: 18),
                    label: const Text(
                      'Enroll Employee',
                      style: TextStyle(
                          fontSize: 13.5, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          )
        : CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            slivers: [
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. 2x2 Business KPI Grid (Dashboard Style)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _buildDashboardKpiCard(
                                  icon: Icons.people_alt_rounded,
                                  iconColor: const Color(0xFF2563EB),
                                  iconBg: const Color(0xFFEFF6FF),
                                  title: 'Total Staff',
                                  value: '$totalCount',
                                  trendText: totalCount > 0
                                      ? '$totalCount Staff'
                                      : null,
                                  trendColor: const Color(0xFF2563EB),
                                  onTap: () {},
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _buildDashboardKpiCard(
                                  icon: Icons.check_circle_rounded,
                                  iconColor: const Color(0xFF10B981),
                                  iconBg: const Color(0xFFECFDF5),
                                  title: 'Present Today',
                                  value: '$presentToday',
                                  trendText: totalCount > 0
                                      ? '${((presentToday / (totalCount > 0 ? totalCount : 1)) * 100).toStringAsFixed(0)}%'
                                      : null,
                                  trendColor: const Color(0xFF10B981),
                                  onTap: () {
                                    try {
                                      provider.setEmployeeSubTabIndex(1);
                                    } catch (_) {}
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: _buildDashboardKpiCard(
                                  icon: Icons.access_time_filled_rounded,
                                  iconColor: const Color(0xFFF59E0B),
                                  iconBg: const Color(0xFFFFFBEB),
                                  title: 'Late / Leave',
                                  value: '$lateAndLeaveCount',
                                  trendText: lateAndLeaveCount > 0
                                      ? '$lateAndLeaveCount Staff'
                                      : null,
                                  trendColor: const Color(0xFFF59E0B),
                                  onTap: () {
                                    try {
                                      provider.setEmployeeSubTabIndex(1);
                                    } catch (_) {}
                                  },
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _buildDashboardKpiCard(
                                  icon: Icons.payments_rounded,
                                  iconColor: const Color(0xFF8B5CF6),
                                  iconBg: const Color(0xFFF5F3FF),
                                  title: 'Advances Due',
                                  value: '₹${totalAdvances.toStringAsFixed(0)}',
                                  trendText:
                                      totalAdvances > 0 ? 'Due' : 'Cleared',
                                  trendColor: totalAdvances > 0
                                      ? const Color(0xFFD97706)
                                      : const Color(0xFF10B981),
                                  onTap: () {
                                    try {
                                      provider.setEmployeeSubTabIndex(2);
                                    } catch (_) {}
                                  },
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 10),

                    // 3. Search Bar
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x040F172A),
                              blurRadius: 6,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: TextField(
                          controller: _searchCtrl,
                          onChanged: provider.setSearchQuery,
                          style: const TextStyle(
                              fontSize: 13.5, color: Color(0xFF0F172A)),
                          decoration: InputDecoration(
                            hintText: 'Search staff by name, ID, or role...',
                            hintStyle: const TextStyle(
                                color: Color(0xFF94A3B8), fontSize: 13),
                            prefixIcon: const Icon(Icons.search_rounded,
                                size: 20, color: Color(0xFF64748B)),
                            suffixIcon: provider.searchQuery.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear,
                                        size: 16, color: Color(0xFF64748B)),
                                    onPressed: () {
                                      _searchCtrl.clear();
                                      provider.setSearchQuery('');
                                    },
                                  )
                                : null,
                            isDense: true,
                            border: InputBorder.none,
                            contentPadding:
                                const EdgeInsets.symmetric(vertical: 11),
                          ),
                        ),
                      ),
                    ),

                    // 4. Department Filter Pills (When multiple departments exist)
                    if (departments.length > 2) ...[
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          children: departments.map((dept) {
                            final isSelected =
                                _selectedDepartment.toLowerCase() ==
                                    dept.toLowerCase();
                            final count = provider.getDepartmentCount(dept);

                            return Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: () => setState(
                                    () => _selectedDepartment = dept),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? const Color(0xFF2563EB)
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: isSelected
                                          ? const Color(0xFF2563EB)
                                          : const Color(0xFFE2E8F0),
                                    ),
                                    boxShadow: isSelected
                                        ? [
                                            BoxShadow(
                                              color: const Color(0xFF2563EB)
                                                  .withValues(alpha: 0.25),
                                              blurRadius: 6,
                                              offset: const Offset(0, 2),
                                            ),
                                          ]
                                        : null,
                                  ),
                                  child: Text(
                                    '$dept ($count)',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: isSelected
                                          ? FontWeight.w700
                                          : FontWeight.w600,
                                      color: isSelected
                                          ? Colors.white
                                          : const Color(0xFF64748B),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],

                    const SizedBox(height: 10),
                    const Divider(height: 1, color: Color(0xFFF1F5F9)),
                    const SizedBox(height: 4),
                  ],
                ),
              ),

              // 5. Staff Cards
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final emp = employees[index];
                      final advanceBal =
                          provider.getEmployeeOutstandingAdvance(emp.id);
                      final todayRecord =
                          provider.getRecordForEmployee(emp.id);

                      return _buildEmployeeProfileCard(
                        context,
                        provider,
                        emp,
                        advanceBal,
                        todayRecord,
                      );
                    },
                    childCount: employees.length,
                  ),
                ),
              ),
            ],
          );

    if (!widget.showAppBar) {
      return content;
    }

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text('Staff ($totalCount)'),
        actions: [
          IconButton(
            tooltip: 'Enroll Staff',
            icon: const Icon(Icons.person_add_alt_1_rounded, color: AppTheme.primary, size: 22),
            onPressed: () => showEnrollEmployeeDialog(context, provider),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: content,
    );
  }

  Widget _buildDashboardKpiCard({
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
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFF1F5F9), width: 1.2),
          boxShadow: const [
            BoxShadow(
              color: Color(0x050F172A),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Top: Icon + Chevron
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(icon, color: iconColor, size: 16),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
                  color: Color(0xFF94A3B8),
                ),
              ],
            ),
            const SizedBox(height: 6),
            // Title
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF475569),
              ),
            ),
            const SizedBox(height: 2),
            // Value + Trend Pill
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  if (trendText != null && trendColor != null) ...[
                    const SizedBox(width: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 4.5, vertical: 1),
                      decoration: BoxDecoration(
                        color: trendColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        trendText,
                        style: TextStyle(
                          fontSize: 9,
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

  Widget _buildEmployeeProfileCard(
    BuildContext context,
    AdminProvider provider,
    Employee emp,
    double advanceBal,
    AttendanceRecord? todayRecord,
  ) {
    // Today's attendance status styling
    final status = todayRecord?.status;
    Color statusBg;
    Color statusColor;
    String statusLabel;
    IconData statusIcon;

    switch (status) {
      case AttendanceStatus.present:
        statusBg = const Color(0xFFECFDF5);
        statusColor = const Color(0xFF059669);
        statusIcon = Icons.check_circle_rounded;
        statusLabel = 'Present';
        break;
      case AttendanceStatus.late:
        statusBg = const Color(0xFFFFFBEB);
        statusColor = const Color(0xFFD97706);
        statusIcon = Icons.access_time_filled_rounded;
        statusLabel = 'Late';
        break;
      case AttendanceStatus.absent:
        statusBg = const Color(0xFFFEF2F2);
        statusColor = const Color(0xFFDC2626);
        statusIcon = Icons.cancel_rounded;
        statusLabel = 'Absent';
        break;
      case AttendanceStatus.halfDay:
        statusBg = const Color(0xFFF0F9FF);
        statusColor = const Color(0xFF0284C7);
        statusIcon = Icons.timelapse_rounded;
        statusLabel = 'Half Day';
        break;
      case AttendanceStatus.onLeave:
        statusBg = const Color(0xFFEEF2FF);
        statusColor = const Color(0xFF4F46E5);
        statusIcon = Icons.beach_access_rounded;
        statusLabel = 'On Leave';
        break;
      case null:
        statusBg = const Color(0xFFF1F5F9);
        statusColor = const Color(0xFF94A3B8);
        statusIcon = Icons.radio_button_unchecked_rounded;
        statusLabel = 'Unmarked';
        break;
    }

    return Container(
      key: ValueKey(emp.id),
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x030F172A),
            blurRadius: 5,
            offset: Offset(0, 1.5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => showEmployeeMonthlyAttendanceSheet(context, emp),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Avatar Squircle
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: const Color(0xFFDBEAFE)),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    emp.avatarInitials,
                    style: const TextStyle(
                      color: Color(0xFF2563EB),
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 9),

                // Employee Name, ID, Designation & Department
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: Text(
                              emp.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                                letterSpacing: -0.2,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            flex: 2,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 4.5, vertical: 1),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(
                                    color: const Color(0xFFE2E8F0)),
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  emp.employeeId,
                                  style: const TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF475569),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 1.5),
                      Text(
                        emp.salary > 0
                            ? '${emp.designation} • ${emp.department} • ₹${emp.salary.toStringAsFixed(0)}/mo'
                            : '${emp.designation} • ${emp.department}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10,
                          color: Color(0xFF64748B),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),

                // Right Badges: Status Pill & Advance Due Pill
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 90),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2.5),
                        decoration: BoxDecoration(
                          color: statusBg,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(statusIcon, size: 9.5, color: statusColor),
                            const SizedBox(width: 3),
                            Flexible(
                              child: Text(
                                statusLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                  color: statusColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (advanceBal > 0) ...[
                        const SizedBox(height: 2),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 5, vertical: 1.5),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF3C7),
                            borderRadius: BorderRadius.circular(4),
                            border:
                                Border.all(color: const Color(0xFFFDE68A)),
                          ),
                          child: Text(
                            '₹${advanceBal.toStringAsFixed(0)} Adv',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 8.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFB45309),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(width: 2),

                // 3-dot Menu
                PopupMenuButton<String>(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  iconSize: 18,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  icon: const Icon(Icons.more_vert_rounded,
                      color: Color(0xFF94A3B8)),
                  tooltip: 'Staff Options',
                  onSelected: (val) {
                    if (val == 'attendance') {
                      showEmployeeMonthlyAttendanceSheet(context, emp);
                    } else if (val == 'advance') {
                      showGiveAdvanceDialog(
                        context,
                        provider,
                        preselectedEmployee: emp,
                      );
                    } else if (val == 'edit') {
                      showEnrollEmployeeDialog(
                        context,
                        provider,
                        employeeToEdit: emp,
                      );
                    } else if (val == 'delete') {
                      _confirmDelete(context, provider, emp);
                    }
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: 'attendance',
                      child: Row(
                        children: [
                          Icon(Icons.calendar_month_rounded,
                              size: 17, color: Color(0xFF2563EB)),
                          SizedBox(width: 8),
                          Text('Monthly Attendance',
                              style: TextStyle(fontSize: 13)),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'advance',
                      child: Row(
                        children: [
                          Icon(Icons.payments_rounded,
                              size: 17, color: Color(0xFFD97706)),
                          SizedBox(width: 8),
                          Text('Give Advance',
                              style: TextStyle(fontSize: 13)),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(Icons.edit_outlined, size: 17),
                          SizedBox(width: 8),
                          Text('Edit Details',
                              style: TextStyle(fontSize: 13)),
                        ],
                      ),
                    ),
                    PopupMenuDivider(),
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete_outline_rounded,
                              color: Color(0xFFDC2626), size: 17),
                          SizedBox(width: 8),
                          Text(
                            'Delete Staff',
                            style: TextStyle(
                                color: Color(0xFFDC2626), fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _confirmDelete(
    BuildContext context,
    AdminProvider provider,
    Employee emp,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Employee'),
        content: Text(
          'Remove ${emp.name} (${emp.employeeId}) from staff list?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () async {
              Navigator.pop(ctx);
              await provider.deleteEmployee(emp.id);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Employee removed.'),
                  ),
                );
              }
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
