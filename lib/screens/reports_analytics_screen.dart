import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/admin_provider.dart';
import '../services/file_download_service.dart';
import '../theme/app_theme.dart';
import '../utils/date_utils.dart';

class _DayTrendItem {
  final String day;
  final double pct;
  final bool isHigh;
  final String dateStr;

  const _DayTrendItem({
    required this.day,
    required this.pct,
    required this.isHigh,
    required this.dateStr,
  });
}

class ReportsAnalyticsScreen extends StatefulWidget {
  final bool showAppBar;
  const ReportsAnalyticsScreen({super.key, this.showAppBar = true});

  @override
  State<ReportsAnalyticsScreen> createState() => _ReportsAnalyticsScreenState();
}

class _ReportsAnalyticsScreenState extends State<ReportsAnalyticsScreen> {
  String _selectedPeriod = 'This Month';
  static const List<String> _periods = ['This Week', 'This Month', 'Last Month', 'Q1 2026'];

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AdminProvider>();
    final total = provider.totalEmployeesCount;
    final present = provider.presentCount;
    final lateCount = provider.lateCount;
    final onLeave = provider.onLeaveCount;
    final absent = provider.absentCount;

    // Calculate real rates
    final safeTotal = total > 0 ? total : 1;
    final presentPct = total > 0 ? ((present / safeTotal) * 100).round() : 0;
    final latePct = total > 0 ? ((lateCount / safeTotal) * 100).round() : 0;
    final leavePct = total > 0 ? ((onLeave / safeTotal) * 100).round() : 0;
    final absentPct = total > 0 ? ((absent / safeTotal) * 100).round() : 0;

    final content = SafeArea(
        top: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Period Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Executive Analytics • $_selectedPeriod',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF64748B),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Attendance Performance',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryBlue.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.calendar_month_rounded,
                            size: 14, color: AppTheme.primaryBlue),
                        const SizedBox(width: 4),
                        Text(
                          AppDateUtils.formatMonthYearShort(provider.selectedDate),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryBlue,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Dedicated Monthly Report Download Hero Banner
              _buildMonthlyDownloadBanner(context, provider),
              const SizedBox(height: 16),

              // Overview Donut Card
              _buildOverviewCard(
                total: total,
                presentPct: presentPct,
                latePct: latePct,
                leavePct: leavePct,
                absentPct: absentPct,
                presentCount: present,
                lateCount: lateCount,
                leaveCount: onLeave,
                absentCount: absent,
              ),
              const SizedBox(height: 16),

              // 3 KPI Highlights Row
              Row(
                children: [
                  Expanded(
                    child: _buildMetricHighlight(
                      title: 'Total Enrolled',
                      value: '$total',
                      subtitle: total > 0 ? 'Active team members' : 'No staff yet',
                      icon: Icons.groups_outlined,
                      color: const Color(0xFF0066D6),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildMetricHighlight(
                      title: 'On-Time',
                      value: '$presentPct%',
                      subtitle: '$present of $total staff',
                      icon: Icons.check_circle_outline,
                      color: AppTheme.success,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildMetricHighlight(
                      title: 'Late Ratio',
                      value: '$latePct%',
                      subtitle: '$lateCount recorded late',
                      icon: Icons.access_time_outlined,
                      color: AppTheme.warning,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Daily Report Bar Chart Card
              _buildDailyReportCard(provider),
              const SizedBox(height: 24),
            ],
          ),
        ),
      );

    if (!widget.showAppBar) {
      return content;
    }

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            'Attendance Report',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.filter_list_rounded),
            tooltip: 'Filter Period',
            initialValue: _selectedPeriod,
            onSelected: (val) {
              setState(() => _selectedPeriod = val);
            },
            itemBuilder: (ctx) => _periods.map((p) {
              return PopupMenuItem(
                value: p,
                child: Text(p),
              );
            }).toList(),
          ),
          IconButton(
            icon: const Icon(Icons.file_download_outlined),
            tooltip: 'Export Payroll Report',
            onPressed: () => _showExportPayrollSheet(context, provider),
          ),
        ],
      ),
      body: content,
    );
  }

  // --- MONTHLY REPORT DOWNLOAD HERO BANNER ---
  Widget _buildMonthlyDownloadBanner(
    BuildContext context,
    AdminProvider provider,
  ) {
    final now = DateTime.now();
    final monthName = AppDateUtils.getMonthName(now.month);
    final totalStaff = provider.totalEmployeesCount;
    final totalAdvances = provider.totalAdvancesDisbursedThisMonth;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0F172A), // Slate 900
            Color(0xFF1E3A8A), // Executive Blue
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x200F172A),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.calendar_month_rounded, size: 13, color: Colors.white),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          'Monthly Export • $monthName ${now.year}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.info_outline_rounded, size: 18, color: Colors.white70),
                tooltip: 'What is included in the report?',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: () => _showReportInfoDialog(context),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Download Monthly Attendance Report',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Export complete staff attendance, total worked days, advances taken, and net payable salary for any calendar month in Excel / CSV format.',
            style: TextStyle(
              fontSize: 12.5,
              height: 1.35,
              color: Colors.white.withValues(alpha: 0.88),
            ),
          ),
          const SizedBox(height: 14),
          // Quick Stats Pill Row
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Expanded(child: _buildQuickStatItem('$totalStaff Staff', 'Total Active')),
                Container(width: 1, height: 18, color: Colors.white24),
                Expanded(child: _buildQuickStatItem('₹${totalAdvances.toStringAsFixed(0)}', 'Month Advances')),
                Container(width: 1, height: 18, color: Colors.white24),
                Expanded(child: _buildQuickStatItem('Excel / CSV', 'Instant Export')),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // Prominent Button
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                foregroundColor: Colors.white,
                elevation: 1.5,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () => _showExportPayrollSheet(context, provider),
              icon: const Icon(Icons.file_download_rounded, size: 19, color: Colors.white),
              label: const FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'DOWNLOAD MONTHLY REPORT (CSV / EXCEL)',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickStatItem(String val, String label) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            val,
            maxLines: 1,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 1),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            maxLines: 1,
            style: TextStyle(
              fontSize: 10,
              color: Colors.white.withValues(alpha: 0.75),
            ),
          ),
        ),
      ],
    );
  }

  void _showReportInfoDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.description_outlined, color: AppTheme.primary, size: 22),
            SizedBox(width: 10),
            Text('Monthly Report Details', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'The Monthly Attendance & Payroll Report includes:',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textDark),
            ),
            SizedBox(height: 10),
            Text('• Staff ID, Full Name, Department & Designation\n'
                '• Base Monthly Salary\n'
                '• Full Attendance Breakdown: Present, Late, Half-Day, Absent, Leave\n'
                '• Total Days Worked & Compliance (%)\n'
                '• Advance Disbursed in the Month\n'
                '• Total Outstanding Advance Due\n'
                '• Estimated Net Salary Payable\n\n'
                'The exported file is a standard CSV file that opens directly in Microsoft Excel, Google Sheets, or Apple Numbers.',
                style: TextStyle(fontSize: 12.5, color: AppTheme.textSecondary, height: 1.45)),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  // --- OVERVIEW DONUT CARD ---
  Widget _buildOverviewCard({
    required int total,
    required int presentPct,
    required int latePct,
    required int leavePct,
    required int absentPct,
    required int presentCount,
    required int lateCount,
    required int leaveCount,
    required int absentCount,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.borderSubtle),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'Overview',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                    color: AppTheme.textDark,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  total > 0 ? '$total Staff' : 'No Data',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF64748B)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              // Circular Donut
              SizedBox(
                width: 105,
                height: 105,
                child: CustomPaint(
                  painter: _DonutChartPainter(
                    presentPct: presentPct.toDouble(),
                    latePct: latePct.toDouble(),
                    leavePct: leavePct.toDouble(),
                    absentPct: absentPct.toDouble(),
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$presentPct%',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                        const Text(
                          'On-Time',
                          style: TextStyle(
                            fontSize: 10,
                            color: Color(0xFF94A3B8),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),

              // Legend
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildLegendItem('Present', AppTheme.success, '$presentCount ($presentPct%)'),
                    const SizedBox(height: 8),
                    _buildLegendItem('Late', AppTheme.warning, '$lateCount ($latePct%)'),
                    const SizedBox(height: 8),
                    _buildLegendItem('Absent', AppTheme.danger, '$absentCount ($absentPct%)'),
                    const SizedBox(height: 8),
                    _buildLegendItem('On Leave', AppTheme.info, '$leaveCount ($leavePct%)'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(String label, Color color, String value) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF64748B),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1E293B),
          ),
        ),
      ],
    );
  }

  // --- METRIC HIGHLIGHT TILE ---
  Widget _buildMetricHighlight({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderSubtle),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.4,
                color: color,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10.5,
              color: AppTheme.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  // --- DAILY REPORT BAR CHART ---
  Widget _buildDailyReportCard(AdminProvider provider) {
    final anchor = provider.selectedDate;

    // Generate real 7 days ending at anchor date with real compliance calculation
    final days = List<_DayTrendItem>.generate(7, (i) {
      final date = anchor.subtract(Duration(days: 6 - i));
      final dayLabel = AppDateUtils.formatSingleDayLetter(date);
      final pct = provider.getAttendanceRateForDate(date);

      return _DayTrendItem(
        day: dayLabel,
        pct: pct,
        isHigh: pct >= 0.70,
        dateStr: AppDateUtils.formatDayMonthShort(date),
      );
    });

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.borderSubtle),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'Daily Attendance Trend',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E293B),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppTheme.primaryBlue,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Text(
                    'Recorded',
                    style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Attendance compliance across the last 7 calendar days',
            style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
          ),
          const SizedBox(height: 18),

          // Bar Chart Row
          SizedBox(
            height: 150,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: days.map((item) {
                final day = item.day;
                final pct = item.pct;
                final isHigh = item.isHigh;
                const maxBarHeight = 95.0;
                final barHeight = pct > 0 ? (pct * maxBarHeight).clamp(16.0, maxBarHeight) : 8.0;

                return Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          pct > 0 ? '${(pct * 100).toInt()}%' : '-',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            color: isHigh ? AppTheme.primaryBlue : const Color(0xFF94A3B8),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        width: 14,
                        height: maxBarHeight,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        alignment: Alignment.bottomCenter,
                        child: Container(
                          width: 14,
                          height: barHeight,
                          decoration: BoxDecoration(
                            color: pct > 0 ? AppTheme.primaryBlue : const Color(0xFFCBD5E1),
                            borderRadius: BorderRadius.circular(8),
                            gradient: isHigh
                                ? const LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [Color(0xFF3B82F6), Color(0xFF0066D6)],
                                  )
                                : null,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          day,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: pct > 0 ? FontWeight.bold : FontWeight.w500,
                            color: pct > 0 ? const Color(0xFF1E293B) : const Color(0xFF94A3B8),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  // --- EXPORT PAYROLL MODAL ---
  void _showExportPayrollSheet(BuildContext context, AdminProvider provider) {
    showExportPayrollSheet(context, provider);
  }
}

void showExportPayrollSheet(BuildContext context, AdminProvider provider) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _MonthlyExportPayrollSheet(provider: provider),
  );
}

class _MonthlyExportPayrollSheet extends StatefulWidget {
  final AdminProvider provider;

  const _MonthlyExportPayrollSheet({required this.provider});

  @override
  State<_MonthlyExportPayrollSheet> createState() =>
      _MonthlyExportPayrollSheetState();
}

class _MonthlyExportPayrollSheetState
    extends State<_MonthlyExportPayrollSheet> {
  late DateTime _selectedMonthDate;
  late final List<DateTime> _availableMonths;
  bool _isDetailedDaily = false;
  bool _isLoading = false;
  List<dynamic> _monthRecords = [];
  String _generatedCsv = '';

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedMonthDate = DateTime(now.year, now.month, 1);

    // Generate past 12 months for selector
    _availableMonths = List<DateTime>.generate(12, (i) {
      return DateTime(now.year, now.month - i, 1);
    });

    _loadDataForSelectedMonth();
  }

  Future<void> _loadDataForSelectedMonth() async {
    setState(() => _isLoading = true);
    try {
      final records = await widget.provider.getMonthlyAttendanceForAll(
        year: _selectedMonthDate.year,
        month: _selectedMonthDate.month,
      );
      if (mounted) {
        setState(() {
          _monthRecords = records;
          _updateCsv();
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _updateCsv();
          _isLoading = false;
        });
      }
    }
  }

  void _updateCsv() {
    _generatedCsv = widget.provider.generateMonthlyReportCsv(
      year: _selectedMonthDate.year,
      month: _selectedMonthDate.month,
      monthRecords: _monthRecords.cast(),
      isDetailedDaily: _isDetailedDaily,
    );
  }

  String _formatMonthLabel(DateTime d) {
    final now = DateTime.now();
    final monthName = AppDateUtils.getMonthName(d.month);
    if (d.year == now.year && d.month == now.month) {
      return '$monthName ${d.year} (Current)';
    }
    return '$monthName ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final screenHeight = MediaQuery.of(context).size.height;
    final daysInMonth = DateTime(_selectedMonthDate.year, _selectedMonthDate.month + 1, 0).day;
    final totalStaff = widget.provider.totalEmployeesCount;
    final advancesInMonth = widget.provider.getTotalMonthlyAdvances(
      _selectedMonthDate.year,
      _selectedMonthDate.month,
    );

    return Container(
      constraints: BoxConstraints(
        maxHeight: screenHeight * 0.90,
      ),
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle pill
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

            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 12, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppTheme.primaryLight,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.file_download_outlined,
                            color: AppTheme.primary,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'Export Attendance & Payroll',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textDark,
                            ),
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

            // Content
            Flexible(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Month Picker Dropdown
                    const Text(
                      'Select Month to Export *',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.borderSubtle),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<DateTime>(
                          isExpanded: true,
                          value: _selectedMonthDate,
                          icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppTheme.textMuted),
                          items: _availableMonths.map((d) {
                            return DropdownMenuItem<DateTime>(
                              value: d,
                              child: Row(
                                children: [
                                  const Icon(Icons.calendar_month_rounded, size: 16, color: AppTheme.primary),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      _formatMonthLabel(d),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.textDark,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null && val != _selectedMonthDate) {
                              setState(() => _selectedMonthDate = val);
                              _loadDataForSelectedMonth();
                            }
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Report Type Toggle Tabs
                    const Text(
                      'Report Format',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(9),
                            onTap: () {
                              if (_isDetailedDaily) {
                                setState(() {
                                  _isDetailedDaily = false;
                                  _updateCsv();
                                });
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 8.5),
                              decoration: BoxDecoration(
                                color: !_isDetailedDaily
                                    ? const Color(0xFF0F172A)
                                    : const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(9),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                'Monthly Summary',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: !_isDetailedDaily ? FontWeight.w700 : FontWeight.w500,
                                  color: !_isDetailedDaily ? Colors.white : AppTheme.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(9),
                            onTap: () {
                              if (!_isDetailedDaily) {
                                setState(() {
                                  _isDetailedDaily = true;
                                  _updateCsv();
                                });
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 8.5),
                              decoration: BoxDecoration(
                                color: _isDetailedDaily
                                    ? const Color(0xFF0F172A)
                                    : const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(9),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                'Daily Punch Log',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: _isDetailedDaily ? FontWeight.w700 : FontWeight.w500,
                                  color: _isDetailedDaily ? Colors.white : AppTheme.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Quick Stats Strip
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppTheme.borderSubtle),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                '$totalStaff Staff Members',
                                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
                              ),
                            ),
                          ),
                          Container(margin: const EdgeInsets.symmetric(horizontal: 6), width: 1, height: 14, color: const Color(0xFFCBD5E1)),
                          Expanded(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                '$daysInMonth Days in Month',
                                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
                              ),
                            ),
                          ),
                          Container(margin: const EdgeInsets.symmetric(horizontal: 6), width: 1, height: 14, color: const Color(0xFFCBD5E1)),
                          Expanded(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                '₹${advancesInMonth.toStringAsFixed(0)} Adv',
                                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFFD97706)),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // CSV Preview Title
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Report Preview (CSV)',
                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppTheme.textMuted),
                        ),
                        if (_isLoading)
                          const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),

                    // Preview Box
                    Container(
                      height: 140,
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: _isLoading
                          ? const Center(child: CircularProgressIndicator())
                          : SingleChildScrollView(
                              physics: const BouncingScrollPhysics(),
                              child: Text(
                                _generatedCsv,
                                style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 10.5,
                                  color: Color(0xFF334155),
                                  height: 1.4,
                                ),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),

            // Footer Copy Button
            Container(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Color(0xFFF1F5F9))),
              ),
              child: Row(
                children: [
                  // Secondary: Copy to Clipboard
                  Expanded(
                    flex: 4,
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF475569),
                          side: const BorderSide(color: Color(0xFFCBD5E1)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: const Icon(Icons.copy_all_rounded, size: 18),
                        label: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'COPY',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                          ),
                        ),
                        onPressed: _isLoading
                            ? null
                            : () async {
                                await Clipboard.setData(ClipboardData(text: _generatedCsv));
                                if (context.mounted) {
                                  Navigator.pop(context);
                                  final monthName = AppDateUtils.getMonthName(_selectedMonthDate.month);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        '$monthName ${_selectedMonthDate.year} report copied! Ready to paste into Excel or Google Sheets.',
                                      ),
                                      backgroundColor: AppTheme.success,
                                      duration: const Duration(seconds: 3),
                                    ),
                                  );
                                }
                              },
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Primary: Download CSV to Downloads folder
                  Expanded(
                    flex: 6,
                    child: SizedBox(
                      height: 48,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primary,
                          foregroundColor: Colors.white,
                          elevation: 1.5,
                          shadowColor: AppTheme.primary.withValues(alpha: 0.35),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: const Icon(Icons.file_download_rounded, size: 20),
                        label: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'DOWNLOAD CSV',
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 0.3),
                          ),
                        ),
                        onPressed: _isLoading
                            ? null
                            : () async {
                                final monthName = AppDateUtils.getMonthName(_selectedMonthDate.month).toLowerCase();
                                final year = _selectedMonthDate.year;
                                final filename = 'monthly_attendance_report_${monthName}_$year.csv';
                                final savedPath = await FileDownloadService.saveTextFile(
                                  text: _generatedCsv,
                                  filename: filename,
                                );
                                if (context.mounted) {
                                  Navigator.pop(context);
                                  if (savedPath != null) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Row(
                                          children: [
                                            const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: Text(
                                                'Downloaded: $filename to Downloads folder!',
                                                style: const TextStyle(fontWeight: FontWeight.w600),
                                              ),
                                            ),
                                          ],
                                        ),
                                        backgroundColor: AppTheme.success,
                                        duration: const Duration(seconds: 4),
                                        behavior: SnackBarBehavior.floating,
                                        action: SnackBarAction(
                                          label: 'OPEN',
                                          textColor: Colors.white,
                                          onPressed: () => FileDownloadService.openFile(savedPath),
                                        ),
                                      ),
                                    );
                                  } else {
                                    await Clipboard.setData(ClipboardData(text: _generatedCsv));
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('$filename copied to clipboard!'),
                                        backgroundColor: AppTheme.success,
                                      ),
                                    );
                                  }
                                }
                              },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --- CUSTOM PAINTER FOR MULTI-SEGMENT DONUT CHART ---
class _DonutChartPainter extends CustomPainter {
  final double presentPct;
  final double latePct;
  final double leavePct;
  final double absentPct;

  _DonutChartPainter({
    required this.presentPct,
    required this.latePct,
    required this.leavePct,
    required this.absentPct,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 8;
    const strokeWidth = 14.0;

    final basePaint = Paint()
      ..color = const Color(0xFFF1F5F9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..isAntiAlias = true;

    canvas.drawCircle(center, radius, basePaint);

    final total = presentPct + latePct + leavePct + absentPct;
    if (total <= 0) return;

    double startAngle = -math.pi / 2;

    void drawSegment(double pct, Color color) {
      if (pct <= 0) return;
      final sweepAngle = (pct / 100.0) * 2 * math.pi;
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..isAntiAlias = true;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle - 0.05,
        false,
        paint,
      );
      startAngle += sweepAngle;
    }

    drawSegment(presentPct, AppTheme.success);
    drawSegment(latePct, AppTheme.warning);
    drawSegment(absentPct, AppTheme.danger);
    drawSegment(leavePct, AppTheme.info);
  }

  @override
  bool shouldRepaint(covariant _DonutChartPainter oldDelegate) {
    return oldDelegate.presentPct != presentPct ||
        oldDelegate.latePct != latePct ||
        oldDelegate.leavePct != leavePct ||
        oldDelegate.absentPct != absentPct;
  }
}
