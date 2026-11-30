import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/advance_payment.dart';
import '../models/attendance_record.dart';
import '../models/employee.dart';
import '../providers/admin_provider.dart';
import '../services/pdf_export_service.dart';
import '../theme/app_theme.dart';
import '../utils/date_utils.dart';
import 'give_advance_sheet.dart';
import 'monthly_attendance_export_dialog.dart';

void showEmployeeMonthlyAttendanceSheet(
  BuildContext context,
  Employee employee, {
  DateTime? initialMonth,
}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) => _EmployeeMonthlyAttendanceSheet(
      employee: employee,
      initialMonth: initialMonth ?? DateTime.now(),
    ),
  );
}

class _EmployeeMonthlyAttendanceSheet extends StatefulWidget {
  final Employee employee;
  final DateTime initialMonth;

  const _EmployeeMonthlyAttendanceSheet({
    required this.employee,
    required this.initialMonth,
  });

  @override
  State<_EmployeeMonthlyAttendanceSheet> createState() =>
      _EmployeeMonthlyAttendanceSheetState();
}

class _EmployeeMonthlyAttendanceSheetState
    extends State<_EmployeeMonthlyAttendanceSheet> {
  late DateTime _currentMonth;
  bool _isLoading = true;
  List<AttendanceRecord> _monthRecords = [];
  Map<String, AttendanceRecord> _recordsByDateKey = {};

  int _presentCount = 0;
  int _lateCount = 0;
  int _absentCount = 0;
  int _halfDayCount = 0;
  int _onLeaveCount = 0;

  void _recalculateMonthlyStats() {
    int p = 0;
    int l = 0;
    int ab = 0;
    int hd = 0;
    int ol = 0;
    for (final r in _monthRecords) {
      switch (r.status) {
        case AttendanceStatus.present:
          p++;
          break;
        case AttendanceStatus.late:
          l++;
          break;
        case AttendanceStatus.absent:
          ab++;
          break;
        case AttendanceStatus.halfDay:
          hd++;
          break;
        case AttendanceStatus.onLeave:
          ol++;
          break;
      }
    }
    _presentCount = p;
    _lateCount = l;
    _absentCount = ab;
    _halfDayCount = hd;
    _onLeaveCount = ol;
  }

  @override
  void initState() {
    super.initState();
    _currentMonth = DateTime(widget.initialMonth.year, widget.initialMonth.month, 1);
    _loadMonthData();
  }

  Future<void> _loadMonthData() async {
    setState(() => _isLoading = true);
    final provider = context.read<AdminProvider>();
    final records = await provider.getMonthlyAttendanceForEmployee(
      employeeId: widget.employee.id,
      year: _currentMonth.year,
      month: _currentMonth.month,
    );

    if (!mounted) return;

    final map = <String, AttendanceRecord>{};
    for (final r in records) {
      map[AppDateUtils.formatDateKey(r.date)] = r;
    }

    setState(() {
      _monthRecords = records;
      _recordsByDateKey = map;
      _recalculateMonthlyStats();
      _isLoading = false;
    });
  }

  void _previousMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month - 1, 1);
    });
    _loadMonthData();
  }

  void _nextMonth() {
    final now = DateTime.now();
    final next = DateTime(_currentMonth.year, _currentMonth.month + 1, 1);
    if (next.isAfter(DateTime(now.year, now.month + 1, 1))) return;
    setState(() {
      _currentMonth = next;
    });
    _loadMonthData();
  }

  Future<void> _exportPayslipPdf(BuildContext context, AdminProvider provider) async {
    final outstandingDue = provider.getEmployeeOutstandingAdvance(widget.employee.id);
    final daysInMonth = DateTime(_currentMonth.year, _currentMonth.month + 1, 0).day;
    final dailyRate = daysInMonth > 0 ? (widget.employee.salary / daysInMonth) : 0.0;
    final unpaidAbsentDeduction = (_absentCount * dailyRate).clamp(0.0, widget.employee.salary);
    final netPayable = (widget.employee.salary - unpaidAbsentDeduction - outstandingDue).clamp(0.0, double.infinity);

    final pdfBytes = await PdfExportService.generateMonthlyPayslipPdf(
      employee: widget.employee,
      month: _currentMonth,
      records: _monthRecords,
      presentCount: _presentCount,
      lateCount: _lateCount,
      absentCount: _absentCount,
      halfDayCount: _halfDayCount,
      onLeaveCount: _onLeaveCount,
      baseSalary: widget.employee.salary,
      advanceDeductions: outstandingDue,
      netPayable: netPayable,
      companyName: provider.companyName,
      companyAddress: provider.companyAddress,
    );

    if (!context.mounted) return;
    final filename = 'Payslip_${widget.employee.name.replaceAll(' ', '_')}_${_currentMonth.year}_${_currentMonth.month}.pdf';
    final monthName = AppDateUtils.getMonthName(_currentMonth.month);
    PdfExportService.showPdfExportSheet(
      context: context,
      bytes: pdfBytes,
      filename: filename,
      documentTitle: 'Salary Payslip • $monthName ${_currentMonth.year}',
      documentSubtitle: '${widget.employee.name} • Net Payable: ₹${netPayable.toStringAsFixed(0)}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final daysInMonth = DateTime(_currentMonth.year, _currentMonth.month + 1, 0).day;
    final isCurrentMonth = _currentMonth.year == now.year && _currentMonth.month == now.month;

    final provider = context.watch<AdminProvider>();
    final outstandingDue = provider.getEmployeeOutstandingAdvance(widget.employee.id);
    final allEmpAdvances = provider.getAdvancesForEmployee(widget.employee.id);

    final monthAdvances = allEmpAdvances.where((adv) {
      return adv.date.year == _currentMonth.year &&
          adv.date.month == _currentMonth.month &&
          adv.status != AdvanceStatus.cancelled;
    }).toList();

    final monthAdvanceTotal = monthAdvances.fold<double>(0.0, (sum, a) => sum + a.amount);
    final monthAdvancesCount = monthAdvances.length;

    final advancesByDateKey = <String, double>{};
    for (final adv in monthAdvances) {
      final key = AppDateUtils.formatDateKey(adv.date);
      advancesByDateKey[key] = (advancesByDateKey[key] ?? 0.0) + adv.amount;
    }

    // Cached monthly statistics
    final presentCount = _presentCount;
    final lateCount = _lateCount;
    final absentCount = _absentCount;
    final halfDayCount = _halfDayCount;

    final totalAttended = presentCount + lateCount + halfDayCount;
    final maxPastDays = isCurrentMonth ? now.day : daysInMonth;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.92,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: true,
        bottom: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle bar
            const SizedBox(height: 8),
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 8),

            // Header: Avatar, Name, Employee ID, Close
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: AppTheme.primaryLight,
                    child: Text(
                      widget.employee.avatarInitials,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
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
                          widget.employee.salary > 0
                              ? '${widget.employee.employeeId} • ${widget.employee.department} • Salary: ₹${widget.employee.salary.toStringAsFixed(0)}/mo'
                              : '${widget.employee.employeeId} • ${widget.employee.department} • Shift: ${widget.employee.shift}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppTheme.textMuted,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.picture_as_pdf_rounded, size: 20),
                    color: const Color(0xFFDC2626),
                    tooltip: 'Download / Print PDF Payslip',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                    onPressed: () => _exportPayslipPdf(context, provider),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    icon: const Icon(Icons.file_download_outlined, size: 20),
                    color: AppTheme.primary,
                    tooltip: 'Download Monthly Attendance (CSV)',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                    onPressed: () => showMonthlyAttendanceExportSheet(
                      context,
                      provider,
                      selectedMonth: _currentMonth,
                      preselectedEmployee: widget.employee,
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20),
                    color: AppTheme.textMuted,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            const Divider(height: 1, color: Color(0xFFF1F5F9)),

            // Month Navigator Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              color: const Color(0xFFF8FAFC),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left_rounded, size: 22),
                    color: AppTheme.primary,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                    onPressed: _previousMonth,
                    tooltip: 'Previous Month',
                  ),
                  Row(
                    children: [
                      const Icon(Icons.calendar_month_rounded, size: 16, color: AppTheme.primary),
                      const SizedBox(width: 6),
                      Text(
                        AppDateUtils.formatMonthYearLong(_currentMonth),
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                          color: AppTheme.textDark,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right_rounded, size: 22),
                    color: isCurrentMonth ? Colors.grey.shade300 : AppTheme.primary,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                    onPressed: isCurrentMonth ? null : _nextMonth,
                    tooltip: 'Next Month',
                  ),
                ],
              ),
            ),

            // KPI Summary Strip
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(
                  bottom: BorderSide(color: Color(0xFFF1F5F9)),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _buildMetricPill(
                      label: 'Present',
                      value: '$presentCount',
                      color: AppTheme.success,
                      bgColor: AppTheme.successBg,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _buildMetricPill(
                      label: 'Late',
                      value: '$lateCount',
                      color: AppTheme.warningText,
                      bgColor: AppTheme.warningBg,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _buildMetricPill(
                      label: 'Absent',
                      value: _onLeaveCount > 0
                          ? '$absentCount ($_onLeaveCount lve)'
                          : '$absentCount',
                      color: AppTheme.danger,
                      bgColor: AppTheme.dangerBg,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _buildMetricPill(
                      label: 'Worked',
                      value: '$totalAttended/$maxPastDays',
                      color: AppTheme.primary,
                      bgColor: AppTheme.primaryLight,
                    ),
                  ),
                ],
              ),
            ),

            // Advance Balance & Monthly Disbursal Card (Guaranteed Zero Overflow)
            _buildAdvanceInfoCard(
              context,
              provider,
              outstandingDue,
              monthAdvanceTotal,
              monthAdvancesCount,
            ),

            // Section Subheader: Days List
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Daily Ledger ($daysInMonth Days)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    borderRadius: BorderRadius.circular(6),
                    onTap: () => showMonthlyAttendanceExportSheet(
                      context,
                      provider,
                      selectedMonth: _currentMonth,
                      preselectedEmployee: widget.employee,
                    ),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.file_download_outlined, size: 14, color: AppTheme.primary),
                          SizedBox(width: 4),
                          Text(
                            'Download Sheet',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Scrollable Daily Attendance Breakdown
            Flexible(
              child: _isLoading
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(40),
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      ),
                    )
                  : ListView.builder(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 2, 16, 20),
                      itemCount: daysInMonth,
                      // For current month: Today down to 1st first, followed by upcoming days
                      itemBuilder: (context, index) {
                        final int dayNumber;
                        if (isCurrentMonth) {
                          if (index < now.day) {
                            // First part: today down to 1st (most relevant first!)
                            dayNumber = now.day - index;
                          } else {
                            // Second part: upcoming days (tomorrow to end of month)
                            dayNumber = (now.day + 1) + (index - now.day);
                          }
                        } else {
                          // Past months: last day of month down to 1st
                          dayNumber = daysInMonth - index;
                        }

                        final dayDate = DateTime(_currentMonth.year, _currentMonth.month, dayNumber);
                        final dateKey = AppDateUtils.formatDateKey(dayDate);
                        final record = _recordsByDateKey[dateKey];
                        final dayAdvance = advancesByDateKey[dateKey];

                        return _buildDailyRow(context, dayDate, record, now, dayAdvance);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricPill({
    required String label,
    required String value,
    required Color color,
    required Color bgColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 7),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.15)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: color.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdvanceInfoCard(
    BuildContext context,
    AdminProvider provider,
    double outstandingDue,
    double monthAdvanceTotal,
    int monthAdvancesCount,
  ) {
    final hasDue = outstandingDue > 0;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 2),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: hasDue ? const Color(0xFFFFFBEB) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: hasDue ? const Color(0xFFFDE68A) : AppTheme.borderSubtle,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: hasDue ? const Color(0xFFFEF3C7) : const Color(0xFFE2E8F0),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              Icons.payments_rounded,
              color: hasDue ? const Color(0xFFD97706) : AppTheme.textMuted,
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Advance Balance: ',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      Text(
                        '₹${outstandingDue.toStringAsFixed(0)}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: hasDue ? const Color(0xFFD97706) : AppTheme.success,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: hasDue ? const Color(0xFFFEF3C7) : AppTheme.successBg,
                          borderRadius: BorderRadius.circular(4),
                          border: hasDue ? Border.all(color: const Color(0xFFFDE68A)) : null,
                        ),
                        child: Text(
                          hasDue ? 'DUE' : 'CLEARED',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: hasDue ? const Color(0xFFD97706) : AppTheme.successText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.employee.salary > 0
                      ? (hasDue
                          ? 'Upcoming salary: ₹${((widget.employee.salary - outstandingDue).clamp(0.0, double.infinity)).toStringAsFixed(0)} (Base ₹${widget.employee.salary.toStringAsFixed(0)} − ₹${outstandingDue.toStringAsFixed(0)} advance)'
                          : 'Full salary payable: ₹${widget.employee.salary.toStringAsFixed(0)} (No advance dues)')
                      : (monthAdvanceTotal > 0
                          ? 'Given in ${AppDateUtils.formatMonthYearShort(_currentMonth)}: ₹${monthAdvanceTotal.toStringAsFixed(0)} ($monthAdvancesCount payment${monthAdvancesCount > 1 ? 's' : ''})'
                          : (hasDue
                              ? 'Deductible from monthly payroll'
                              : 'No active loans or advance dues')),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppTheme.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFDC2626),
              side: const BorderSide(color: Color(0xFFFCA5A5)),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              minimumSize: const Size(0, 32),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () => _exportPayslipPdf(context, provider),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.picture_as_pdf_rounded, size: 13),
                SizedBox(width: 3),
                Text(
                  'Payslip',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFD97706),
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: const Size(0, 32),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () {
              showGiveAdvanceDialog(
                context,
                provider,
                preselectedEmployee: widget.employee,
              );
            },
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.add_rounded, size: 14),
                SizedBox(width: 2),
                Text(
                  'Advance',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyRow(
    BuildContext context,
    DateTime dayDate,
    AttendanceRecord? record,
    DateTime now, [
    double? dayAdvanceAmount,
  ]) {
    final isToday = dayDate.year == now.year && dayDate.month == now.month && dayDate.day == now.day;
    final isFuture = dayDate.isAfter(DateTime(now.year, now.month, now.day));
    final isSunday = dayDate.weekday == DateTime.sunday;

    String statusTitle;
    Color statusBg;
    Color statusColor;
    IconData statusIcon;

    if (isFuture) {
      statusTitle = 'Upcoming';
      statusBg = const Color(0xFFF1F5F9);
      statusColor = AppTheme.textMuted;
      statusIcon = Icons.hourglass_empty_rounded;
    } else if (record != null) {
      switch (record.status) {
        case AttendanceStatus.present:
          statusTitle = 'Present';
          statusBg = AppTheme.successBg;
          statusColor = AppTheme.successText;
          statusIcon = Icons.check_circle_rounded;
          break;
        case AttendanceStatus.late:
          statusTitle = 'Late';
          statusBg = AppTheme.warningBg;
          statusColor = AppTheme.warningText;
          statusIcon = Icons.access_time_filled_rounded;
          break;
        case AttendanceStatus.absent:
          statusTitle = 'Absent';
          statusBg = AppTheme.dangerBg;
          statusColor = AppTheme.dangerText;
          statusIcon = Icons.cancel_rounded;
          break;
        case AttendanceStatus.halfDay:
          statusTitle = 'Half Day';
          statusBg = AppTheme.cyanBg;
          statusColor = AppTheme.cyanText;
          statusIcon = Icons.timelapse_rounded;
          break;
        case AttendanceStatus.onLeave:
          statusTitle = 'On Leave';
          statusBg = AppTheme.infoBg;
          statusColor = AppTheme.infoText;
          statusIcon = Icons.beach_access_rounded;
          break;
      }
    } else if (isSunday) {
      statusTitle = 'Sunday Off';
      statusBg = const Color(0xFFF1F5F9);
      statusColor = AppTheme.textSecondary;
      statusIcon = Icons.weekend_rounded;
    } else {
      statusTitle = 'Unmarked';
      statusBg = const Color(0xFFF8FAFC);
      statusColor = AppTheme.textMuted;
      statusIcon = Icons.radio_button_unchecked_rounded;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color: isToday ? AppTheme.primaryLight.withValues(alpha: 0.3) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isToday ? AppTheme.primary.withValues(alpha: 0.4) : AppTheme.borderSubtle,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: isFuture
              ? null
              : () => _showEditDayDialog(context, dayDate, record),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                // Day Date Number Box
                Container(
                  width: 44,
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  decoration: BoxDecoration(
                    color: isToday ? AppTheme.primary : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isToday ? AppTheme.primary : AppTheme.borderSubtle,
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        '${dayDate.day}',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: isToday ? Colors.white : AppTheme.textDark,
                          height: 1.1,
                        ),
                      ),
                      Text(
                        AppDateUtils.formatSingleDayLetter(dayDate),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: isToday ? Colors.white70 : AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),

                // Details Column (Date, Check-in, Notes)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            AppDateUtils.formatDayMonthShort(dayDate),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: isToday ? FontWeight.w800 : FontWeight.w600,
                              color: AppTheme.textDark,
                            ),
                          ),
                          if (isToday) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                              decoration: BoxDecoration(
                                color: AppTheme.primary,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                'TODAY',
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                          if (dayAdvanceAmount != null && dayAdvanceAmount > 0) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEF3C7),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: const Color(0xFFFDE68A)),
                              ),
                              child: Text(
                                '₹${dayAdvanceAmount.toStringAsFixed(0)} Adv',
                                style: const TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFFB45309),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        record != null
                            ? (record.notes != null && record.notes!.isNotEmpty
                                ? record.notes!
                                : (statusTitle == 'Present'
                                    ? 'Full day attendance'
                                    : (statusTitle == 'Half Day'
                                        ? 'Half day attendance'
                                        : (statusTitle == 'Late'
                                            ? 'Late arrival recorded'
                                            : (statusTitle == 'Absent'
                                                ? 'Marked absent'
                                                : statusTitle)))))
                            : (isFuture
                                ? 'Scheduled working day'
                                : (isSunday ? 'Weekly holiday' : 'Not marked')),
                        style: TextStyle(
                          fontSize: 11,
                          color: isFuture || isSunday ? AppTheme.textLight : AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),

                // Status Badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: statusBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(statusIcon, size: 14, color: statusColor),
                      const SizedBox(width: 4),
                      Text(
                        statusTitle,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: statusColor,
                        ),
                      ),
                    ],
                  ),
                ),

                if (!isFuture) ...[
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 16,
                    color: AppTheme.textLight,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showEditDayDialog(
    BuildContext context,
    DateTime dayDate,
    AttendanceRecord? existing,
  ) {
    final provider = context.read<AdminProvider>();
    AttendanceStatus selectedStatus = existing?.status ?? AttendanceStatus.present;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (editCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return SafeArea(
            top: false,
            bottom: true,
            child: Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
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
                      const SizedBox(height: 14),
                      Text(
                        'Edit Attendance for ${AppDateUtils.formatDayMonthYear(dayDate)}',
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Staff: ${widget.employee.name} (${widget.employee.employeeId})',
                        style: const TextStyle(fontSize: 12.5, color: AppTheme.textMuted),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Select Status:',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _buildStatusChoiceChip(
                            label: 'Present',
                            icon: Icons.check_circle_rounded,
                            color: AppTheme.success,
                            isSelected: selectedStatus == AttendanceStatus.present,
                            onTap: () => setDialogState(() => selectedStatus = AttendanceStatus.present),
                          ),
                          _buildStatusChoiceChip(
                            label: 'Late',
                            icon: Icons.access_time_filled_rounded,
                            color: AppTheme.warningText,
                            isSelected: selectedStatus == AttendanceStatus.late,
                            onTap: () => setDialogState(() => selectedStatus = AttendanceStatus.late),
                          ),
                          _buildStatusChoiceChip(
                            label: 'Absent',
                            icon: Icons.cancel_rounded,
                            color: AppTheme.danger,
                            isSelected: selectedStatus == AttendanceStatus.absent,
                            onTap: () => setDialogState(() => selectedStatus = AttendanceStatus.absent),
                          ),
                          _buildStatusChoiceChip(
                            label: 'Half Day',
                            icon: Icons.timelapse_rounded,
                            color: AppTheme.cyanText,
                            isSelected: selectedStatus == AttendanceStatus.halfDay,
                            onTap: () => setDialogState(() => selectedStatus = AttendanceStatus.halfDay),
                          ),
                          _buildStatusChoiceChip(
                            label: 'Leave',
                            icon: Icons.beach_access_rounded,
                            color: AppTheme.infoText,
                            isSelected: selectedStatus == AttendanceStatus.onLeave,
                            onTap: () => setDialogState(() => selectedStatus = AttendanceStatus.onLeave),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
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
                          onPressed: () async {
                            Navigator.pop(ctx);
                            final dateKey = AppDateUtils.formatDateKey(dayDate);
                            final docId = '${widget.employee.id}_$dateKey';
                            final updatedRecord = AttendanceRecord(
                              id: docId,
                              employeeId: widget.employee.id,
                              employeeName: widget.employee.name,
                              department: widget.employee.department,
                              date: dayDate,
                              status: selectedStatus,
                              checkInTime: selectedStatus == AttendanceStatus.present || selectedStatus == AttendanceStatus.late
                                  ? (existing?.checkInTime ?? DateTime(dayDate.year, dayDate.month, dayDate.day, 9, 15))
                                  : null,
                              checkOutTime: existing?.checkOutTime,
                              mode: existing?.mode ?? 'Office',
                            );

                            setState(() {
                              _recordsByDateKey[dateKey] = updatedRecord;
                              final idx = _monthRecords.indexWhere((r) => AppDateUtils.isSameDay(r.date, dayDate));
                              if (idx >= 0) {
                                _monthRecords[idx] = updatedRecord;
                              } else {
                                _monthRecords.add(updatedRecord);
                              }
                              _recalculateMonthlyStats();
                            });

                            await provider.saveAttendanceRecord(updatedRecord);
                          },
                          icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                          label: const Text(
                            'Save Update',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatusChoiceChip({
    required String label,
    required IconData icon,
    required Color color,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.12) : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? color : AppTheme.borderSubtle,
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: isSelected ? color : AppTheme.textMuted),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? color : AppTheme.textDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
