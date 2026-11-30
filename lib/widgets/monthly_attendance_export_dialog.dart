import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/attendance_record.dart';
import '../models/employee.dart';
import '../providers/admin_provider.dart';
import '../theme/app_theme.dart';
import '../utils/date_utils.dart';

/// Shows a comprehensive monthly attendance download & export sheet.
/// Can be invoked for All Employees or for a Single Specific Employee.
void showMonthlyAttendanceExportSheet(
  BuildContext context,
  AdminProvider provider, {
  DateTime? selectedMonth,
  Employee? preselectedEmployee,
}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) => _MonthlyAttendanceExportSheet(
      provider: provider,
      initialMonth: selectedMonth ?? provider.selectedDate,
      preselectedEmployee: preselectedEmployee,
    ),
  );
}

class _MonthlyAttendanceExportSheet extends StatefulWidget {
  final AdminProvider provider;
  final DateTime initialMonth;
  final Employee? preselectedEmployee;

  const _MonthlyAttendanceExportSheet({
    required this.provider,
    required this.initialMonth,
    this.preselectedEmployee,
  });

  @override
  State<_MonthlyAttendanceExportSheet> createState() =>
      _MonthlyAttendanceExportSheetState();
}

class _MonthlyAttendanceExportSheetState
    extends State<_MonthlyAttendanceExportSheet> {
  late DateTime _selectedMonthDate;
  late final List<DateTime> _availableMonths;
  Employee? _selectedEmployee;
  bool _isDetailedDaily = false;
  bool _isLoading = false;
  List<AttendanceRecord> _monthRecords = [];
  String _generatedCsv = '';

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedMonthDate = DateTime(widget.initialMonth.year, widget.initialMonth.month, 1);
    _selectedEmployee = widget.preselectedEmployee;

    // Generate past 12 months for quick month selector
    _availableMonths = List<DateTime>.generate(12, (i) {
      return DateTime(now.year, now.month - i, 1);
    });

    _loadDataForSelectedMonth();
  }

  Future<void> _loadDataForSelectedMonth() async {
    setState(() => _isLoading = true);
    try {
      List<AttendanceRecord> records;
      if (_selectedEmployee != null) {
        records = await widget.provider.getMonthlyAttendanceForEmployee(
          employeeId: _selectedEmployee!.id,
          year: _selectedMonthDate.year,
          month: _selectedMonthDate.month,
        );
      } else {
        records = await widget.provider.getMonthlyAttendanceForAll(
          year: _selectedMonthDate.year,
          month: _selectedMonthDate.month,
        );
      }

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
    if (_selectedEmployee != null) {
      _generatedCsv = widget.provider.generateSingleEmployeeMonthlyCsv(
        employee: _selectedEmployee!,
        year: _selectedMonthDate.year,
        month: _selectedMonthDate.month,
        monthRecords: _monthRecords,
      );
    } else {
      _generatedCsv = widget.provider.generateMonthlyReportCsv(
        year: _selectedMonthDate.year,
        month: _selectedMonthDate.month,
        monthRecords: _monthRecords,
        isDetailedDaily: _isDetailedDaily,
      );
    }
  }

  String _formatMonthLabel(DateTime d) {
    final now = DateTime.now();
    final monthName = AppDateUtils.getMonthName(d.month);
    if (d.year == now.year && d.month == now.month) {
      return '$monthName ${d.year} (Current)';
    }
    return '$monthName ${d.year}';
  }

  Future<void> _handleDownloadCsv() async {
    if (_generatedCsv.trim().isEmpty) return;

    final monthName = AppDateUtils.getMonthName(_selectedMonthDate.month);
    final year = _selectedMonthDate.year;
    final filePrefix = _selectedEmployee != null
        ? 'attendance_${_selectedEmployee!.name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_')}_${monthName.toLowerCase()}_$year'
        : 'attendance_report_${monthName.toLowerCase()}_$year';
    final filename = '$filePrefix.csv';

    // Always copy to clipboard for quick access
    await Clipboard.setData(ClipboardData(text: _generatedCsv));

    String? savedFilePath;
    if (!kIsWeb) {
      try {
        Directory? targetDir;
        if (Platform.isWindows) {
          final profile = Platform.environment['USERPROFILE'];
          if (profile != null) {
            final dl = Directory('$profile\\Downloads');
            if (await dl.exists()) targetDir = dl;
          }
        } else if (Platform.isAndroid) {
          final dl = Directory('/storage/emulated/0/Download');
          if (await dl.exists()) {
            targetDir = dl;
          } else {
            final sdDl = Directory('/sdcard/Download');
            if (await sdDl.exists()) targetDir = sdDl;
          }
        } else if (Platform.isMacOS || Platform.isLinux) {
          final home = Platform.environment['HOME'];
          if (home != null) {
            final dl = Directory('$home/Downloads');
            if (await dl.exists()) targetDir = dl;
          }
        }

        targetDir ??= Directory.current;
        final file = File('${targetDir.path}${Platform.pathSeparator}$filename');
        await file.writeAsString(_generatedCsv);
        savedFilePath = file.path;
      } catch (e) {
        debugPrint('File save exception: $e');
      }
    }

    if (!mounted) return;
    Navigator.pop(context);

    if (savedFilePath != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Downloaded: $filename to Downloads folder & copied to clipboard!',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          backgroundColor: AppTheme.success,
          duration: const Duration(seconds: 4),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '$monthName $year report copied to clipboard! Ready to paste into Excel or Google Sheets.',
          ),
          backgroundColor: AppTheme.success,
          duration: const Duration(seconds: 3),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final screenHeight = MediaQuery.of(context).size.height;
    final monthName = AppDateUtils.getMonthName(_selectedMonthDate.month);
    final daysInMonth = DateTime(_selectedMonthDate.year, _selectedMonthDate.month + 1, 0).day;
    final totalStaff = widget.provider.totalEmployeesCount;

    return Container(
      constraints: BoxConstraints(
        maxHeight: screenHeight * 0.92,
      ),
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            // Drag Handle
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 10, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // Header Row
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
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
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _selectedEmployee != null
                              ? 'Download Attendance Sheet'
                              : 'Download Monthly Attendance',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                            color: AppTheme.textDark,
                          ),
                        ),
                        Text(
                          _selectedEmployee != null
                              ? '${_selectedEmployee!.name} • ${_selectedEmployee!.employeeId} • $monthName ${_selectedMonthDate.year}'
                              : '$totalStaff Staff • $monthName ${_selectedMonthDate.year} • Excel / CSV',
                          style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20),
                    color: AppTheme.textMuted,
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Color(0xFFF1F5F9)),

            // Scrollable Content
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                children: [
                  // Filter / Scope Selector (if preselectedEmployee is null)
                  if (widget.preselectedEmployee == null) ...[
                    const Text(
                      'Staff Scope',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.borderSubtle),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedEmployee?.id ?? 'ALL',
                          isExpanded: true,
                          icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppTheme.primary),
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textDark,
                          ),
                          items: [
                            DropdownMenuItem<String>(
                              value: 'ALL',
                              child: Row(
                                children: [
                                  const Icon(Icons.people_alt_outlined, size: 16, color: AppTheme.primary),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'All Staff ($totalStaff employees)',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ...widget.provider.employees.map((emp) {
                              return DropdownMenuItem<String>(
                                value: emp.id,
                                child: Text(
                                  '${emp.name} (${emp.employeeId} - ${emp.department})',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              );
                            }),
                          ],
                          onChanged: (val) {
                            setState(() {
                              if (val == null || val == 'ALL') {
                                _selectedEmployee = null;
                              } else {
                                _selectedEmployee = widget.provider.getEmployeeById(val);
                              }
                            });
                            _loadDataForSelectedMonth();
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Month Selector Section
                  const Text(
                    'Select Month to Export *',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.borderSubtle),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<DateTime>(
                        value: _selectedMonthDate,
                        isExpanded: true,
                        icon: const Icon(Icons.calendar_month_rounded, color: AppTheme.primary, size: 18),
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textDark,
                        ),
                        items: _availableMonths.map((d) {
                          return DropdownMenuItem<DateTime>(
                            value: d,
                            child: Text(_formatMonthLabel(d)),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _selectedMonthDate = val);
                            _loadDataForSelectedMonth();
                          }
                        },
                      ),
                    ),
                  ),

                  // Quick Month Chips
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    children: _availableMonths.take(4).map((d) {
                      final isSelected = d.year == _selectedMonthDate.year && d.month == _selectedMonthDate.month;
                      final label = '${AppDateUtils.getMonthName(d.month).substring(0, 3)} ${d.year}';
                      return ChoiceChip(
                        label: Text(label),
                        selected: isSelected,
                        onSelected: (selected) {
                          if (selected) {
                            setState(() => _selectedMonthDate = d);
                            _loadDataForSelectedMonth();
                          }
                        },
                        selectedColor: AppTheme.primaryLight,
                        backgroundColor: Colors.transparent,
                        labelStyle: TextStyle(
                          fontSize: 11.5,
                          fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                          color: isSelected ? AppTheme.primary : AppTheme.textMuted,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: BorderSide(
                            color: isSelected ? AppTheme.primary : AppTheme.borderSubtle,
                            width: isSelected ? 1.2 : 1,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),

                  // Report Format Toggle (Only if All Staff selected)
                  if (_selectedEmployee == null) ...[
                    const Text(
                      'Report Format',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () {
                              setState(() {
                                _isDetailedDaily = false;
                                _updateCsv();
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 10),
                              decoration: BoxDecoration(
                                color: !_isDetailedDaily ? AppTheme.primaryLight : const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: !_isDetailedDaily ? AppTheme.primary : AppTheme.borderSubtle,
                                  width: !_isDetailedDaily ? 1.4 : 1,
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.table_chart_rounded,
                                    size: 16,
                                    color: !_isDetailedDaily ? AppTheme.primary : AppTheme.textMuted,
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      'Monthly Summary',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: !_isDetailedDaily ? FontWeight.w800 : FontWeight.w600,
                                        color: !_isDetailedDaily ? AppTheme.primary : AppTheme.textMuted,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () {
                              setState(() {
                                _isDetailedDaily = true;
                                _updateCsv();
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 10),
                              decoration: BoxDecoration(
                                color: _isDetailedDaily ? AppTheme.primaryLight : const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: _isDetailedDaily ? AppTheme.primary : AppTheme.borderSubtle,
                                  width: _isDetailedDaily ? 1.4 : 1,
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.view_headline_rounded,
                                    size: 16,
                                    color: _isDetailedDaily ? AppTheme.primary : AppTheme.textMuted,
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      'Daily Punch Log',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: _isDetailedDaily ? FontWeight.w800 : FontWeight.w600,
                                        color: _isDetailedDaily ? AppTheme.primary : AppTheme.textMuted,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Overview Stats Strip
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.borderSubtle),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildStatCol('Days in Month', '$daysInMonth Days'),
                        _buildStatCol('Attendance Records', '${_monthRecords.length}'),
                        if (_selectedEmployee != null)
                          _buildStatCol('Monthly Salary', '₹${_selectedEmployee!.salary.toStringAsFixed(0)}')
                        else
                          _buildStatCol('Total Staff', '$totalStaff'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // CSV Preview Section
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(
                          'Report Preview (CSV / Excel)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textDark,
                          ),
                        ),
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
                  Container(
                    height: 140,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F172A),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SingleChildScrollView(
                        child: Text(
                          _isLoading ? 'Loading data from database...' : _generatedCsv,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 11,
                            color: Color(0xFFE2E8F0),
                            height: 1.4,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Footer Download & Copy Actions
            Container(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Color(0xFFF1F5F9))),
              ),
              child: Row(
                children: [
                  // Secondary Copy Button
                  Expanded(
                    flex: 2,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.primary,
                        side: const BorderSide(color: AppTheme.primary, width: 1.2),
                        minimumSize: const Size(0, 48),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.copy_rounded, size: 18),
                      label: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'Copy CSV',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                      ),
                      onPressed: _isLoading
                          ? null
                          : () async {
                              await Clipboard.setData(ClipboardData(text: _generatedCsv));
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('CSV copied! Ready to paste into Excel or Sheets.'),
                                    backgroundColor: AppTheme.success,
                                    duration: Duration(seconds: 2),
                                  ),
                                );
                              }
                            },
                    ),
                  ),
                  const SizedBox(width: 10),

                  // Primary Download Button
                  Expanded(
                    flex: 3,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primary,
                        foregroundColor: Colors.white,
                        elevation: 1.5,
                        minimumSize: const Size(0, 48),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.file_download_rounded, size: 20),
                      label: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'DOWNLOAD CSV FILE',
                          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, letterSpacing: 0.3),
                        ),
                      ),
                      onPressed: _isLoading ? null : _handleDownloadCsv,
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

  Widget _buildStatCol(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: AppTheme.textDark,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
        ),
      ],
    );
  }
}
