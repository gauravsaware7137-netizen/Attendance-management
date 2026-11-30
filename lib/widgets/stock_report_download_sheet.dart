import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/inventory_item.dart';
import '../providers/admin_provider.dart';
import '../theme/app_theme.dart';
import '../utils/date_utils.dart';

/// Shows a comprehensive stock data export sheet with Month, 6-Month, and Year filters.
void showStockReportDownloadSheet(BuildContext context, AdminProvider provider) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetCtx) => _StockReportDownloadSheet(provider: provider),
  );
}

class _StockReportDownloadSheet extends StatefulWidget {
  final AdminProvider provider;

  const _StockReportDownloadSheet({required this.provider});

  @override
  State<_StockReportDownloadSheet> createState() =>
      _StockReportDownloadSheetState();
}

class _StockReportDownloadSheetState extends State<_StockReportDownloadSheet> {
  // Range selection: 'month', '6month', 'year'
  String _selectedRange = 'month';
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);
  bool _isSaving = false;

  List<DateTime> get _availableMonths {
    final now = DateTime.now();
    return List.generate(6, (i) {
      return DateTime(now.year, now.month - i, 1);
    });
  }

  (int added, int reduced, int count) _calculateSummary() {
    final now = DateTime.now();
    DateTime startDate;
    DateTime endDate = DateTime(now.year, now.month, now.day, 23, 59, 59);

    if (_selectedRange == '6month') {
      startDate = DateTime(now.year, now.month - 5, 1);
    } else if (_selectedRange == 'year') {
      startDate = DateTime(now.year, 1, 1);
    } else {
      startDate = DateTime(_selectedMonth.year, _selectedMonth.month, 1);
      final lastDay = DateTime(_selectedMonth.year, _selectedMonth.month + 1, 0).day;
      endDate = DateTime(_selectedMonth.year, _selectedMonth.month, lastDay, 23, 59, 59);
    }

    int added = 0;
    int reduced = 0;
    int count = 0;

    for (final tx in widget.provider.inventoryTransactions) {
      if (!tx.date.isBefore(startDate) && !tx.date.isAfter(endDate)) {
        count++;
        if (tx.type == InventoryTransactionType.restock ||
            (tx.type == InventoryTransactionType.adjustment && tx.quantity > 0) ||
            tx.type == InventoryTransactionType.returnItem) {
          added += tx.quantity.abs();
        } else {
          reduced += tx.quantity.abs();
        }
      }
    }

    return (added, reduced, count);
  }

  Future<void> _handleDownloadCsv() async {
    setState(() => _isSaving = true);

    final csvData = widget.provider.generateStockReportCsv(
      rangeType: _selectedRange,
      selectedMonth: _selectedMonth,
    );

    final now = DateTime.now();
    String fileSuffix;
    if (_selectedRange == '6month') {
      fileSuffix = 'last_6_months_${now.year}';
    } else if (_selectedRange == 'year') {
      fileSuffix = 'full_year_${now.year}';
    } else {
      final mName = AppDateUtils.getMonthName(_selectedMonth.month).toLowerCase();
      fileSuffix = '${mName}_${_selectedMonth.year}';
    }

    final filename = 'stock_report_$fileSuffix.csv';

    // Copy to clipboard
    await Clipboard.setData(ClipboardData(text: csvData));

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
        await file.writeAsString(csvData);
        savedFilePath = file.path;
      } catch (e) {
        debugPrint('Stock report save exception: $e');
      }
    }

    if (!mounted) return;
    setState(() => _isSaving = false);
    Navigator.pop(context);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                savedFilePath != null
                    ? 'Saved: $filename to Downloads & copied to clipboard!'
                    : 'Report copied to clipboard! (Ready to paste in Excel / Sheets)',
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF16A34A),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final (added, reduced, count) = _calculateSummary();
    final generatedCsv = widget.provider.generateStockReportCsv(
      rangeType: _selectedRange,
      selectedMonth: _selectedMonth,
    );

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (ctx, scrollController) {
        return Column(
          children: [
            // Drag Handle
            const SizedBox(height: 12),
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Sheet Title Row
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0FDF4),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFBBF7D0)),
                    ),
                    child: const Icon(
                      Icons.file_download_outlined,
                      color: Color(0xFF16A34A),
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'Download Stock Data',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.3,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Excel / CSV report for accounting & stock audit',
                          style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20, color: Color(0xFF94A3B8)),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            const Divider(height: 1, color: Color(0xFFF1F5F9)),

            // Content Area
            Expanded(
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                children: [
                  // Range Selection Header
                  const Text(
                    'Select Download Period:',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF334155),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // 3 Filter Pills: By Month, Last 6 Months, By Year
                  Row(
                    children: [
                      Expanded(
                        child: _buildRangeFilterChip(
                          label: 'By Month',
                          rangeKey: 'month',
                          icon: Icons.calendar_view_month_rounded,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildRangeFilterChip(
                          label: '6 Months',
                          rangeKey: '6month',
                          icon: Icons.date_range_rounded,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildRangeFilterChip(
                          label: 'By Year',
                          rangeKey: 'year',
                          icon: Icons.calendar_today_rounded,
                        ),
                      ),
                    ],
                  ),

                  // If "By Month" is selected: show horizontal month picker
                  if (_selectedRange == 'month') ...[
                    const SizedBox(height: 12),
                    const Text(
                      'Select Month:',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 6),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      child: Row(
                        children: _availableMonths.map((m) {
                          final isSelected =
                              m.year == _selectedMonth.year && m.month == _selectedMonth.month;
                          final monthLabel =
                              '${AppDateUtils.getMonthName(m.month)} ${m.year}';
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              label: Text(monthLabel),
                              selected: isSelected,
                              labelStyle: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: isSelected ? Colors.white : const Color(0xFF475569),
                              ),
                              selectedColor: const Color(0xFF16A34A),
                              backgroundColor: const Color(0xFFF8FAFC),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                                side: BorderSide(
                                  color: isSelected ? const Color(0xFF16A34A) : const Color(0xFFE2E8F0),
                                ),
                              ),
                              onSelected: (_) {
                                setState(() => _selectedMonth = m);
                              },
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],

                  const SizedBox(height: 16),

                  // Live Summary Stats Card
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.analytics_outlined, size: 15, color: Color(0xFF64748B)),
                            const SizedBox(width: 6),
                            Text(
                              _getPeriodTitle(),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF334155),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: _buildMetricMiniCard(
                                label: 'Stock Added',
                                value: '+$added',
                                color: const Color(0xFF16A34A),
                                bg: const Color(0xFFF0FDF4),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _buildMetricMiniCard(
                                label: 'Sold / Reduced',
                                value: '-$reduced',
                                color: const Color(0xFFDC2626),
                                bg: const Color(0xFFFEF2F2),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _buildMetricMiniCard(
                                label: 'Records',
                                value: '$count',
                                color: AppTheme.primary,
                                bg: AppTheme.primaryLight,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // CSV Preview Section
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Report Preview (CSV / Excel):',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF475569),
                        ),
                      ),
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(0, 0),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        icon: const Icon(Icons.copy_rounded, size: 13, color: AppTheme.primary),
                        label: const Text(
                          'Copy CSV',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primary,
                          ),
                        ),
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: generatedCsv));
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('CSV copied! Ready to paste into Excel or Sheets.'),
                                backgroundColor: Color(0xFF1E293B),
                                behavior: SnackBarBehavior.floating,
                                duration: Duration(seconds: 2),
                              ),
                            );
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Container(
                    height: 130,
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F172A),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFF334155)),
                    ),
                    child: SingleChildScrollView(
                      child: Text(
                        generatedCsv,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 10.5,
                          color: Color(0xFFE2E8F0),
                          height: 1.35,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Bottom Action Bar: Download Button
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
              ),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF16A34A),
                    foregroundColor: Colors.white,
                    elevation: 1,
                    shadowColor: const Color(0xFF16A34A).withValues(alpha: 0.3),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.file_download_rounded, size: 20),
                  label: Text(
                    _isSaving ? 'SAVING REPORT...' : 'DOWNLOAD CSV FILE',
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, letterSpacing: 0.3),
                  ),
                  onPressed: _isSaving ? null : _handleDownloadCsv,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildRangeFilterChip({
    required String label,
    required String rangeKey,
    required IconData icon,
  }) {
    final isSelected = _selectedRange == rangeKey;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => setState(() => _selectedRange = rangeKey),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFF0FDF4) : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? const Color(0xFF16A34A) : const Color(0xFFE2E8F0),
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 18,
              color: isSelected ? const Color(0xFF16A34A) : const Color(0xFF64748B),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected ? const Color(0xFF16A34A) : const Color(0xFF475569),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricMiniCard({
    required String label,
    required String value,
    required Color color,
    required Color bg,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  String _getPeriodTitle() {
    final now = DateTime.now();
    if (_selectedRange == '6month') {
      final start = DateTime(now.year, now.month - 5, 1);
      return 'Summary: Last 6 Months (${AppDateUtils.getMonthName(start.month)} - ${AppDateUtils.getMonthName(now.month)})';
    } else if (_selectedRange == 'year') {
      return 'Summary: Full Year ${now.year}';
    } else {
      return 'Summary: ${AppDateUtils.getMonthName(_selectedMonth.month)} ${_selectedMonth.year}';
    }
  }
}
