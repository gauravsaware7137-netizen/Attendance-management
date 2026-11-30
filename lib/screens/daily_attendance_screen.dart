import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/attendance_record.dart';
import '../models/employee.dart';
import '../providers/admin_provider.dart';
import '../theme/app_theme.dart';
import '../utils/date_utils.dart';
import '../widgets/enroll_employee_sheet.dart';
import '../widgets/employee_monthly_attendance_sheet.dart';
import '../widgets/monthly_attendance_export_dialog.dart';
import '../widgets/qr_attendance_kiosk_sheet.dart';

class DailyAttendanceScreen extends StatefulWidget {
  final bool showAppBar;
  const DailyAttendanceScreen({super.key, this.showAppBar = true});

  @override
  State<DailyAttendanceScreen> createState() => _DailyAttendanceScreenState();
}

class _DailyAttendanceScreenState extends State<DailyAttendanceScreen> {
  late final TextEditingController _searchCtrl;
  String _statusFilter = 'All'; // 'All', 'Present', 'Late', 'Absent', 'Leave'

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
    final selectedDate = provider.selectedDate;
    final dateStr = AppDateUtils.formatDayMonthYear(selectedDate);
    final fullDateStr = AppDateUtils.formatDayMonthYearFull(selectedDate);
    final isToday = AppDateUtils.isSameDay(selectedDate, DateTime.now());

    final total = provider.totalEmployeesCount;
    final present = provider.presentCount;
    final lateCount = provider.lateCount;
    final onLeave = provider.onLeaveCount;
    final absent = provider.absentCount;

    // Filtered staff list by department/search query and attendance status
    final employees = provider.filterByStatus(provider.filteredEmployees, _statusFilter);

    final content = Column(
        children: [
          // 1. Unified Clean Date Bar with Attendance Summary
          Container(
            margin: const EdgeInsets.fromLTRB(16, 6, 16, 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x040F172A),
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.chevron_left_rounded, size: 20, color: Color(0xFF475569)),
                        tooltip: 'Previous Day',
                        padding: EdgeInsets.zero,
                        onPressed: provider.previousDay,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: selectedDate,
                            firstDate: DateTime(2025),
                            lastDate: DateTime(2030),
                          );
                          if (picked != null) {
                            provider.setSelectedDate(picked);
                          }
                        },
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.calendar_today_rounded,
                              size: 15,
                              color: Color(0xFF2563EB),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                fullDateStr,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                            ),
                            if (isToday) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEFF6FF),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'TODAY',
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF2563EB),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.chevron_right_rounded, size: 20, color: Color(0xFF475569)),
                        tooltip: 'Next Day',
                        padding: EdgeInsets.zero,
                        onPressed: provider.nextDay,
                      ),
                    ),
                    if (!isToday) ...[
                      const SizedBox(width: 6),
                      TextButton(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          minimumSize: const Size(0, 30),
                        ),
                        onPressed: provider.goToToday,
                        child: const Text('Today', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF2563EB))),
                      ),
                    ],
                  ],
                ),
                if (total > 0) ...[
                  const SizedBox(height: 10),
                  const Divider(height: 1, color: Color(0xFFF1F5F9)),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Row(
                            children: [
                              Text(
                                '$present of $total Present',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF10B981),
                                ),
                              ),
                              if (lateCount > 0) ...[
                                const Text(' • ', style: TextStyle(color: Color(0xFF94A3B8))),
                                Text(
                                  '$lateCount Late',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFFF59E0B),
                                  ),
                                ),
                              ],
                              if (absent > 0) ...[
                                const Text(' • ', style: TextStyle(color: Color(0xFF94A3B8))),
                                Text(
                                  '$absent Absent',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFFEF4444),
                                  ),
                                ),
                              ],
                              if (onLeave > 0) ...[
                                const Text(' • ', style: TextStyle(color: Color(0xFF94A3B8))),
                                Text(
                                  '$onLeave Leave',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF6366F1),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      InkWell(
                        borderRadius: BorderRadius.circular(6),
                        onTap: () => showMonthlyAttendanceExportSheet(
                          context,
                          provider,
                          selectedMonth: selectedDate,
                        ),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.file_download_outlined, size: 15, color: Color(0xFF2563EB)),
                              SizedBox(width: 3),
                              Text(
                                'Download Month',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF2563EB),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          // 2. Search & Filter Bar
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
                style: const TextStyle(fontSize: 13.5, color: Color(0xFF0F172A)),
                decoration: InputDecoration(
                  hintText: 'Search staff by name or ID...',
                  hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                  prefixIcon: const Icon(Icons.search_rounded, size: 20, color: Color(0xFF64748B)),
                  suffixIcon: provider.searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 16, color: Color(0xFF64748B)),
                          onPressed: () {
                            _searchCtrl.clear();
                            provider.setSearchQuery('');
                          },
                        )
                      : null,
                  isDense: true,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 11),
                ),
              ),
            ),
          ),
          if (total > 0) ...[
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  _buildFilterPill('All', total),
                  const SizedBox(width: 6),
                  _buildFilterPill('Present', present),
                  const SizedBox(width: 6),
                  _buildFilterPill('Late', lateCount),
                  const SizedBox(width: 6),
                  _buildFilterPill('Absent', absent),
                  const SizedBox(width: 6),
                  _buildFilterPill('Leave', onLeave),
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),

          // 3. Staff Attendance Cards List
          Expanded(
            child: employees.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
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
                            child: Icon(
                              total == 0
                                  ? Icons.people_alt_rounded
                                  : Icons.search_off_rounded,
                              size: 32,
                              color: const Color(0xFF2563EB),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            total == 0
                                ? 'No Staff Enrolled Yet'
                                : 'No staff found matching filter',
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            total == 0
                                ? 'Enroll staff to begin recording daily attendance.'
                                : 'Try searching with a different name or clearing filter.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF64748B),
                            ),
                          ),
                          if (total == 0) ...[
                            const SizedBox(height: 18),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF2563EB),
                                foregroundColor: Colors.white,
                                elevation: 1,
                                shadowColor: const Color(0xFF2563EB).withValues(alpha: 0.3),
                                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: () => showEnrollEmployeeDialog(context, provider),
                              icon: const Icon(Icons.person_add_rounded, size: 18),
                              label: const Text(
                                'Enroll Staff',
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                    physics: const BouncingScrollPhysics(),
                    itemCount: employees.length,
                    itemBuilder: (context, index) {
                      final emp = employees[index];
                      final record = provider.getRecordForEmployee(emp.id);
                      return _buildAttendanceCard(context, provider, emp, record);
                    },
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
        title: const Text('Attendance'),
        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code_scanner_rounded, color: AppTheme.primary, size: 22),
            tooltip: 'QR Attendance Kiosk',
            onPressed: () => showQrAttendanceKioskSheet(context, provider),
          ),
          IconButton(
            icon: const Icon(Icons.file_download_outlined, color: AppTheme.primary, size: 22),
            tooltip: 'Download Monthly Attendance (CSV / Excel)',
            onPressed: () => showMonthlyAttendanceExportSheet(
              context,
              provider,
              selectedMonth: selectedDate,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                minimumSize: const Size(0, 36),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () async {
                if (total == 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('No staff enrolled yet. Please enroll staff first.'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                  return;
                }

                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    title: const Text('Mark All Present'),
                    content: Text(
                      'Mark all $total staff members as Present for $dateStr?',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Cancel'),
                      ),
                      ElevatedButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Confirm'),
                      ),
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
                        duration: Duration(seconds: 2),
                      ),
                    );
                  }
                }
              },
              icon: const Icon(Icons.done_all_rounded, size: 16),
              label: const Text(
                'Mark All',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
      body: content,
    );
  }

  // ---------------------------------------------------------------------------
  // Quick Filter Pill
  // ---------------------------------------------------------------------------
  Widget _buildFilterPill(String label, int count) {
    final isSelected = _statusFilter == label;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => setState(() => _statusFilter = label),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF2563EB) : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF2563EB)
                : const Color(0xFFE2E8F0),
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: const Color(0xFF2563EB).withValues(alpha: 0.25),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          '$label ($count)',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            color: isSelected ? Colors.white : const Color(0xFF64748B),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Clean Staff Attendance Card
  // ---------------------------------------------------------------------------
  Widget _buildAttendanceCard(
    BuildContext context,
    AdminProvider provider,
    Employee emp,
    AttendanceRecord? record,
  ) {
    final status = record?.status;

    return Container(
      key: ValueKey(emp.id),
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row 1: Avatar, Name, Employee ID, Edit Button
          Row(
            children: [
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => showEmployeeMonthlyAttendanceSheet(context, emp),
                  child: Row(
                    children: [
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
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF2563EB),
                          ),
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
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
                            const SizedBox(height: 1.5),
                            Text(
                              '${emp.employeeId} • ${emp.department}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 10.5,
                                color: Color(0xFF64748B),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Edit remarks & status',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                icon: const Icon(Icons.edit_note_rounded,
                    size: 20, color: Color(0xFF94A3B8)),
                onPressed: () =>
                    _showAttendanceDetailsSheet(context, provider, emp, record),
              ),
            ],
          ),
          const SizedBox(height: 7),

          // Row 2: 4 Direct 1-Tap Status Pills (Present, Late, Half Day, Absent)
          Row(
            children: [
              _buildStatusPill(
                label: 'Present',
                activeColor: const Color(0xFF10B981),
                isSelected: status == AttendanceStatus.present,
                onTap: () => provider.markAttendance(
                  employee: emp,
                  status: AttendanceStatus.present,
                ),
              ),
              const SizedBox(width: 6),
              _buildStatusPill(
                label: 'Late',
                activeColor: const Color(0xFFF59E0B),
                isSelected: status == AttendanceStatus.late,
                onTap: () => provider.markAttendance(
                  employee: emp,
                  status: AttendanceStatus.late,
                ),
              ),
              const SizedBox(width: 6),
              _buildStatusPill(
                label: 'Half Day',
                activeColor: const Color(0xFF0284C7),
                isSelected: status == AttendanceStatus.halfDay,
                onTap: () => provider.markAttendance(
                  employee: emp,
                  status: AttendanceStatus.halfDay,
                ),
              ),
              const SizedBox(width: 6),
              _buildStatusPill(
                label: 'Absent',
                activeColor: const Color(0xFFEF4444),
                isSelected: status == AttendanceStatus.absent,
                onTap: () => provider.markAttendance(
                  employee: emp,
                  status: AttendanceStatus.absent,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusPill({
    required String label,
    required Color activeColor,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6.5),
          decoration: BoxDecoration(
            color: isSelected ? activeColor : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: isSelected ? activeColor : const Color(0xFFE2E8F0),
              width: 1.0,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: activeColor.withValues(alpha: 0.28),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                color: isSelected ? Colors.white : const Color(0xFF64748B),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Modal Sheet for Detailed Adjustments (Punch Times, Work Mode, Notes)
  // ---------------------------------------------------------------------------
  void _showAttendanceDetailsSheet(
    BuildContext context,
    AdminProvider provider,
    Employee emp,
    AttendanceRecord? currentRecord,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => _AttendanceDetailsSheet(
        provider: provider,
        employee: emp,
        initialRecord: currentRecord,
      ),
    );
  }
}

class _AttendanceDetailsSheet extends StatefulWidget {
  final AdminProvider provider;
  final Employee employee;
  final AttendanceRecord? initialRecord;

  const _AttendanceDetailsSheet({
    required this.provider,
    required this.employee,
    required this.initialRecord,
  });

  @override
  State<_AttendanceDetailsSheet> createState() => _AttendanceDetailsSheetState();
}

class _AttendanceDetailsSheetState extends State<_AttendanceDetailsSheet> {
  late AttendanceStatus _selectedStatus;
  DateTime? _checkIn;
  DateTime? _checkOut;
  late String _mode;
  late final TextEditingController _notesController;

  @override
  void initState() {
    super.initState();
    final initialStatus = widget.initialRecord?.status ?? AttendanceStatus.present;
    _selectedStatus = initialStatus == AttendanceStatus.absent ? AttendanceStatus.present : initialStatus;
    _checkIn = widget.initialRecord?.checkInTime;
    _checkOut = widget.initialRecord?.checkOutTime;
    _mode = widget.initialRecord?.mode ?? 'Office';
    _notesController = TextEditingController(text: widget.initialRecord?.notes ?? '');
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final inLabel = AppDateUtils.formatTimeOrFallback(_checkIn, 'Set Time');
    final outLabel = AppDateUtils.formatTimeOrFallback(_checkOut, 'Set Time');
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final screenHeight = MediaQuery.of(context).size.height;

    return Container(
      constraints: BoxConstraints(
        maxHeight: screenHeight * 0.90,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        bottom: true,
        child: Padding(
          padding: EdgeInsets.only(bottom: bottomInset),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Top Drag Handle Pill
              const SizedBox(height: 10),
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // Header: Avatar + Employee Name + ID + Close button
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 12, 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 17,
                            backgroundColor: AppTheme.primaryLight,
                            child: Text(
                              widget.employee.avatarInitials,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.primary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.employee.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.3,
                                    color: AppTheme.textDark,
                                  ),
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  '${widget.employee.employeeId} • ${widget.employee.department}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppTheme.textMuted,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 22),
                      color: AppTheme.textMuted,
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: Color(0xFFF1F5F9)),

              // Scrollable Content Body
              Flexible(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Status Picker
                      const Text(
                        'Select Attendance Status',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                          color: AppTheme.textDark,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: AttendanceStatus.values
                            .where((st) => st != AttendanceStatus.absent)
                            .map((st) {
                          final isSel = _selectedStatus == st;
                          Color chipColor;
                          String label;
                          switch (st) {
                            case AttendanceStatus.present:
                              chipColor = AppTheme.success;
                              label = 'PRESENT';
                              break;
                            case AttendanceStatus.late:
                              chipColor = AppTheme.warning;
                              label = 'LATE';
                              break;
                            case AttendanceStatus.halfDay:
                              chipColor = AppTheme.cyanText;
                              label = 'HALF DAY';
                              break;
                            case AttendanceStatus.onLeave:
                              chipColor = AppTheme.info;
                              label = 'ON LEAVE';
                              break;
                            case AttendanceStatus.absent:
                              chipColor = AppTheme.danger;
                              label = 'ABSENT';
                              break;
                          }

                          return ChoiceChip(
                            label: Text(label),
                            selected: isSel,
                            selectedColor: chipColor,
                            backgroundColor: const Color(0xFFF8FAFC),
                            side: BorderSide(
                              color: isSel ? chipColor : AppTheme.borderSubtle,
                              width: isSel ? 1.5 : 1.0,
                            ),
                            labelStyle: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: isSel ? Colors.white : AppTheme.textSecondary,
                            ),
                            onSelected: (val) {
                              if (val) {
                                setState(() => _selectedStatus = st);
                              }
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 18),

                      // Time Row
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Check-In Time',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12,
                                    color: AppTheme.textDark,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    side: const BorderSide(color: AppTheme.borderSubtle),
                                  ),
                                  icon: const Icon(Icons.login_rounded, size: 16, color: AppTheme.primary),
                                  label: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      inLabel,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.textDark,
                                      ),
                                    ),
                                  ),
                                  onPressed: () async {
                                    final time = await showTimePicker(
                                      context: context,
                                      initialTime: TimeOfDay.now(),
                                    );
                                    if (time != null) {
                                      final d = widget.provider.selectedDate;
                                      setState(() {
                                        _checkIn = DateTime(d.year, d.month, d.day, time.hour, time.minute);
                                      });
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Check-Out Time',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12,
                                    color: AppTheme.textDark,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    side: const BorderSide(color: AppTheme.borderSubtle),
                                  ),
                                  icon: const Icon(Icons.logout_rounded, size: 16, color: AppTheme.textSecondary),
                                  label: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      outLabel,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.textDark,
                                      ),
                                    ),
                                  ),
                                  onPressed: () async {
                                    final time = await showTimePicker(
                                      context: context,
                                      initialTime: TimeOfDay.now(),
                                    );
                                    if (time != null) {
                                      final d = widget.provider.selectedDate;
                                      setState(() {
                                        _checkOut = DateTime(d.year, d.month, d.day, time.hour, time.minute);
                                      });
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // Notes
                      const Text(
                        'Notes / Remarks (Optional)',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 12.5,
                          color: AppTheme.textDark,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _notesController,
                        decoration: InputDecoration(
                          hintText: 'Doctor appointment, traffic delay, reason...',
                          prefixIcon: const Icon(Icons.notes_rounded, size: 18, color: AppTheme.textMuted),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(vertical: 11, horizontal: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(color: AppTheme.borderSubtle),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                  ),
                ),
              ),

              // Pinned Sticky Footer - 100% visible above Android navigation bar
              Container(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: Color(0xFFF1F5F9), width: 1.2)),
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x06000000),
                      blurRadius: 8,
                      offset: Offset(0, -3),
                    ),
                  ],
                ),
                child: SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primary,
                      foregroundColor: Colors.white,
                      elevation: 1.5,
                      shadowColor: AppTheme.primary.withValues(alpha: 0.35),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.check_circle_rounded, size: 20),
                    label: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'SAVE RECORD',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                    onPressed: () async {
                      final emp = widget.employee;
                      final docId = '${emp.id}_${AppDateUtils.formatDateKey(widget.provider.selectedDate)}';
                      final record = AttendanceRecord(
                        id: docId,
                        employeeId: emp.id,
                        employeeName: emp.name,
                        department: emp.department,
                        date: widget.provider.selectedDate,
                        status: _selectedStatus,
                        checkInTime: _checkIn,
                        checkOutTime: _checkOut,
                        mode: _mode,
                        notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
                      );

                      final navigator = Navigator.of(context);
                      await widget.provider.saveAttendanceRecord(record);
                      navigator.pop();
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
