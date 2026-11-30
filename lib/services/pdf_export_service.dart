import 'dart:typed_data';
import 'package:flutter/material.dart' show BuildContext;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'file_download_service.dart';
import '../models/advance_payment.dart';
import '../models/attendance_record.dart';
import '../models/employee.dart';
import '../models/inventory_item.dart';
import '../utils/date_utils.dart';

/// Enterprise PDF document generation and printing/sharing service.
/// Generates high-fidelity PDF documents:
/// 1. Monthly Employee Salary Payslips with full attendance & advance deductions
/// 2. Salary Advance Disbursement Receipts / Vouchers
/// 3. Stock Movement & Inventory Transaction Receipts
class PdfExportService {
  static final PdfColor _primaryColor = PdfColor.fromInt(0xFF1E3A8A); // Deep Slate Blue
  static final PdfColor _secondaryColor = PdfColor.fromInt(0xFF2563EB); // Royal Blue
  static final PdfColor _darkTextColor = PdfColor.fromInt(0xFF0F172A); // Slate 900
  static final PdfColor _mutedTextColor = PdfColor.fromInt(0xFF64748B); // Slate 500
  static final PdfColor _lightBgColor = PdfColor.fromInt(0xFFF8FAFC); // Slate 50
  static final PdfColor _borderColor = PdfColor.fromInt(0xFFE2E8F0); // Slate 200
  static final PdfColor _successColor = PdfColor.fromInt(0xFF16A34A); // Emerald Green
  static final PdfColor _warningColor = PdfColor.fromInt(0xFFD97706); // Amber
  static final PdfColor _dangerColor = PdfColor.fromInt(0xFFDC2626); // Crimson Red

  /// Formats amount into standard currency text safe for Helvetica encoding.
  static String formatCurrency(double amount) {
    return 'Rs. ${amount.toStringAsFixed(0)}';
  }

  // ===========================================================================
  // 1. MONTHLY SALARY PAYSLIP GENERATION
  // ===========================================================================

  static Future<Uint8List> generateMonthlyPayslipPdf({
    required Employee employee,
    required DateTime month,
    required List<AttendanceRecord> records,
    required int presentCount,
    required int lateCount,
    required int absentCount,
    required int halfDayCount,
    required int onLeaveCount,
    required double baseSalary,
    required double advanceDeductions,
    required double netPayable,
    String companyName = 'ATTENDANCE MANAGEMENT SYSTEM',
    String companyAddress = 'Executive Office • Corporate Headquarters',
  }) async {
    final doc = pw.Document(
      title: 'Payslip_${employee.name.replaceAll(' ', '_')}_${AppDateUtils.formatYearMonthKey(month)}',
      author: companyName,
    );

    final monthStr = AppDateUtils.formatMonthYearLong(month);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final dailyRate = daysInMonth > 0 ? (baseSalary / daysInMonth) : 0.0;
    final unpaidAbsentDeduction = (absentCount * dailyRate).clamp(0.0, baseSalary);

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Header Banner
              pw.Container(
                padding: const pw.EdgeInsets.all(16),
                decoration: pw.BoxDecoration(
                  color: _primaryColor,
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          companyName.toUpperCase(),
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 14,
                            fontWeight: pw.FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                        pw.SizedBox(height: 3),
                        pw.Text(
                          companyAddress,
                          style: pw.TextStyle(
                            color: PdfColor.fromInt(0xFFCBD5E1),
                            fontSize: 9,
                          ),
                        ),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Container(
                          padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: pw.BoxDecoration(
                            color: PdfColors.white,
                            borderRadius: pw.BorderRadius.circular(4),
                          ),
                          child: pw.Text(
                            'SALARY PAYSLIP',
                            style: pw.TextStyle(
                              color: _primaryColor,
                              fontSize: 10,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'Period: $monthStr',
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 9,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              pw.SizedBox(height: 14),

              // Employee Details Grid
              pw.Container(
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  color: _lightBgColor,
                  borderRadius: pw.BorderRadius.circular(6),
                  border: pw.Border.all(color: _borderColor),
                ),
                child: pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Expanded(
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          _buildDetailRow('Employee Name:', employee.name, isBold: true),
                          pw.SizedBox(height: 4),
                          _buildDetailRow('Employee ID:', employee.employeeId),
                          pw.SizedBox(height: 4),
                          _buildDetailRow('Department:', employee.department),
                        ],
                      ),
                    ),
                    pw.SizedBox(width: 16),
                    pw.Expanded(
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          _buildDetailRow('Designation:', employee.designation),
                          pw.SizedBox(height: 4),
                          _buildDetailRow('Shift Timings:', employee.shift),
                          pw.SizedBox(height: 4),
                          _buildDetailRow('Issue Date:', AppDateUtils.formatDayMonthYear(DateTime.now())),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              pw.SizedBox(height: 14),

              // Attendance Summary Section
              pw.Text(
                'MONTHLY ATTENDANCE SUMMARY ($monthStr)',
                style: pw.TextStyle(
                  fontSize: 10.5,
                  fontWeight: pw.FontWeight.bold,
                  color: _darkTextColor,
                ),
              ),
              pw.SizedBox(height: 6),
              pw.Container(
                decoration: pw.BoxDecoration(
                  borderRadius: pw.BorderRadius.circular(6),
                  border: pw.Border.all(color: _borderColor),
                ),
                child: pw.Row(
                  children: [
                    _buildStatCell('Days in Month', '$daysInMonth', _darkTextColor),
                    _buildStatCell('Present', '$presentCount', _successColor),
                    _buildStatCell('Late', '$lateCount', _warningColor),
                    _buildStatCell('Half Day', '$halfDayCount', _secondaryColor),
                    _buildStatCell('On Leave', '$onLeaveCount', _secondaryColor),
                    _buildStatCell('Absent', '$absentCount', _dangerColor, isLast: true),
                  ],
                ),
              ),

              pw.SizedBox(height: 14),

              // Earnings & Deductions Tables
              pw.Text(
                'SALARY COMPUTATION & ADVANCE KHATA',
                style: pw.TextStyle(
                  fontSize: 10.5,
                  fontWeight: pw.FontWeight.bold,
                  color: _darkTextColor,
                ),
              ),
              pw.SizedBox(height: 6),
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // Earnings Side
                  pw.Expanded(
                    child: pw.Container(
                      decoration: pw.BoxDecoration(
                        borderRadius: pw.BorderRadius.circular(6),
                        border: pw.Border.all(color: _borderColor),
                      ),
                      child: pw.Column(
                        children: [
                          pw.Container(
                            width: double.infinity,
                            padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            color: const PdfColor.fromInt(0xFFF1F5F9),
                            child: pw.Text(
                              'EARNINGS',
                              style: pw.TextStyle(
                                fontSize: 9.5,
                                fontWeight: pw.FontWeight.bold,
                                color: _darkTextColor,
                              ),
                            ),
                          ),
                          _buildTableRow('Monthly Base Salary', formatCurrency(baseSalary)),
                          _buildTableRow('Daily Wage Rate', formatCurrency(dailyRate)),
                          _buildTableRow(
                            'Gross Earnings',
                            formatCurrency(baseSalary),
                            isTotal: true,
                          ),
                        ],
                      ),
                    ),
                  ),

                  pw.SizedBox(width: 12),

                  // Deductions Side
                  pw.Expanded(
                    child: pw.Container(
                      decoration: pw.BoxDecoration(
                        borderRadius: pw.BorderRadius.circular(6),
                        border: pw.Border.all(color: _borderColor),
                      ),
                      child: pw.Column(
                        children: [
                          pw.Container(
                            width: double.infinity,
                            padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            color: const PdfColor.fromInt(0xFFF1F5F9),
                            child: pw.Text(
                              'DEDUCTIONS',
                              style: pw.TextStyle(
                                fontSize: 9.5,
                                fontWeight: pw.FontWeight.bold,
                                color: _darkTextColor,
                              ),
                            ),
                          ),
                          _buildTableRow('Absent Deduction ($absentCount d)', formatCurrency(unpaidAbsentDeduction)),
                          _buildTableRow('Advance / Loan Recovery', formatCurrency(advanceDeductions)),
                          _buildTableRow(
                            'Total Deductions',
                            formatCurrency(unpaidAbsentDeduction + advanceDeductions),
                            isTotal: true,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              pw.SizedBox(height: 12),

              // Net Payable Banner Box
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: pw.BoxDecoration(
                  color: const PdfColor.fromInt(0xFFF0FDF4),
                  borderRadius: pw.BorderRadius.circular(6),
                  border: pw.Border.all(color: const PdfColor.fromInt(0xFFBBF7D0)),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'NET TAKE-HOME PAYABLE',
                          style: pw.TextStyle(
                            fontSize: 10.5,
                            fontWeight: pw.FontWeight.bold,
                            color: const PdfColor.fromInt(0xFF166534),
                          ),
                        ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          'Base Salary minus Advance Loan Deductions & Absenteeism',
                          style: pw.TextStyle(
                            fontSize: 8,
                            color: PdfColor.fromInt(0xFF15803D),
                          ),
                        ),
                      ],
                    ),
                    pw.Text(
                      formatCurrency(netPayable),
                      style: pw.TextStyle(
                        fontSize: 18,
                        fontWeight: pw.FontWeight.bold,
                        color: const PdfColor.fromInt(0xFF15803D),
                      ),
                    ),
                  ],
                ),
              ),

              pw.Spacer(),

              // Signatures & Endorsement
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Container(
                        width: 160,
                        height: 1,
                        color: _borderColor,
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'Employee Signature',
                        style: pw.TextStyle(fontSize: 8.5, color: _mutedTextColor),
                      ),
                      pw.Text(
                        'Date: ________________',
                        style: pw.TextStyle(fontSize: 8, color: _mutedTextColor),
                      ),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Container(
                        width: 160,
                        height: 1,
                        color: _borderColor,
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'Authorized Signatory & Stamp',
                        style: pw.TextStyle(fontSize: 8.5, color: _mutedTextColor),
                      ),
                      pw.Text(
                        'Date: ${AppDateUtils.formatDayMonthYear(DateTime.now())}',
                        style: pw.TextStyle(fontSize: 8, color: _mutedTextColor),
                      ),
                    ],
                  ),
                ],
              ),

              pw.SizedBox(height: 10),

              // Footer Disclaimer
              pw.Center(
                child: pw.Text(
                  'CONFIDENTIAL • System Generated Salary Slip • For official payroll and employee reference.',
                  style: pw.TextStyle(fontSize: 7.5, color: _mutedTextColor),
                ),
              ),
            ],
          );
        },
      ),
    );

    return doc.save();
  }

  // ===========================================================================
  // 2. SALARY ADVANCE RECEIPT / VOUCHER GENERATION
  // ===========================================================================

  static Future<Uint8List> generateAdvanceReceiptPdf({
    required Employee employee,
    required AdvancePayment payment,
    String companyName = 'ATTENDANCE MANAGEMENT SYSTEM',
    String companyAddress = 'Executive Office • Corporate Headquarters',
  }) async {
    final doc = pw.Document(
      title: 'Advance_Receipt_${payment.id}',
      author: companyName,
    );

    final paymentModeText = payment.paymentMode == PaymentMode.upi
        ? 'UPI / Online'
        : (payment.paymentMode == PaymentMode.bankTransfer ? 'Bank Transfer' : 'Cash');

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Header
              pw.Container(
                padding: const pw.EdgeInsets.all(16),
                decoration: pw.BoxDecoration(
                  color: _primaryColor,
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          companyName.toUpperCase(),
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 13,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 3),
                        pw.Text(
                          companyAddress,
                          style: pw.TextStyle(
                            color: PdfColor.fromInt(0xFFCBD5E1),
                            fontSize: 9,
                          ),
                        ),
                      ],
                    ),
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: pw.BoxDecoration(
                        color: PdfColors.white,
                        borderRadius: pw.BorderRadius.circular(4),
                      ),
                      child: pw.Text(
                        'ADVANCE VOUCHER',
                        style: pw.TextStyle(
                          color: _primaryColor,
                          fontSize: 10,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              pw.SizedBox(height: 16),

              // Voucher Meta
              pw.Container(
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  color: _lightBgColor,
                  borderRadius: pw.BorderRadius.circular(6),
                  border: pw.Border.all(color: _borderColor),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        _buildDetailRow('Voucher No:', payment.id.isNotEmpty ? payment.id : 'ADV-${payment.date.millisecondsSinceEpoch}'),
                        pw.SizedBox(height: 4),
                        _buildDetailRow('Disbursement Date:', AppDateUtils.formatDayMonthYear(payment.date)),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        _buildDetailRow('Payment Mode:', paymentModeText),
                        pw.SizedBox(height: 4),
                        _buildDetailRow('Disbursed By:', payment.disbursedBy),
                      ],
                    ),
                  ],
                ),
              ),

              pw.SizedBox(height: 14),

              // Beneficiary Employee Details
              pw.Text(
                'BENEFICIARY STAFF DETAILS',
                style: pw.TextStyle(
                  fontSize: 10.5,
                  fontWeight: pw.FontWeight.bold,
                  color: _darkTextColor,
                ),
              ),
              pw.SizedBox(height: 6),
              pw.Container(
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  borderRadius: pw.BorderRadius.circular(6),
                  border: pw.Border.all(color: _borderColor),
                ),
                child: pw.Column(
                  children: [
                    _buildDetailRow('Employee Name:', employee.name, isBold: true),
                    pw.SizedBox(height: 4),
                    _buildDetailRow('Employee ID / Code:', employee.employeeId),
                    pw.SizedBox(height: 4),
                    _buildDetailRow('Department & Role:', '${employee.department} • ${employee.designation}'),
                    pw.SizedBox(height: 4),
                    _buildDetailRow('Contact Phone:', employee.phone.isNotEmpty ? employee.phone : 'Not provided'),
                  ],
                ),
              ),

              pw.SizedBox(height: 14),

              // Financial Figures
              pw.Container(
                padding: const pw.EdgeInsets.all(16),
                decoration: pw.BoxDecoration(
                  color: const PdfColor.fromInt(0xFFFFFBEB),
                  borderRadius: pw.BorderRadius.circular(8),
                  border: pw.Border.all(color: const PdfColor.fromInt(0xFFFDE68A)),
                ),
                child: pw.Column(
                  children: [
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                          'AMOUNT DISBURSED',
                          style: pw.TextStyle(
                            fontSize: 12,
                            fontWeight: pw.FontWeight.bold,
                            color: const PdfColor.fromInt(0xFF92400E),
                          ),
                        ),
                        pw.Text(
                          formatCurrency(payment.amount),
                          style: pw.TextStyle(
                            fontSize: 18,
                            fontWeight: pw.FontWeight.bold,
                            color: const PdfColor.fromInt(0xFFB45309),
                          ),
                        ),
                      ],
                    ),
                    pw.SizedBox(height: 8),
                    pw.Divider(height: 1, color: const PdfColor.fromInt(0xFFFDE68A)),
                    pw.SizedBox(height: 8),
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                          'Remaining Khata Balance Due:',
                          style: pw.TextStyle(fontSize: 10, color: _darkTextColor),
                        ),
                        pw.Text(
                          formatCurrency(payment.remainingAmount),
                          style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: _darkTextColor),
                        ),
                      ],
                    ),
                    if (employee.salary > 0) ...[
                      pw.SizedBox(height: 4),
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text(
                            'Estimated Upcoming Salary After Deduction:',
                            style: pw.TextStyle(fontSize: 10, color: _darkTextColor),
                          ),
                          pw.Text(
                            formatCurrency((employee.salary - payment.remainingAmount).clamp(0.0, double.infinity)),
                            style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: _successColor),
                          ),
                        ],
                      ),
                    ],
                    if (payment.notes != null && payment.notes!.isNotEmpty) ...[
                      pw.SizedBox(height: 6),
                      pw.Align(
                        alignment: pw.Alignment.centerLeft,
                        child: pw.Text(
                          'Remarks / Reason: ${payment.notes}',
                          style: pw.TextStyle(fontSize: 9, fontStyle: pw.FontStyle.italic, color: _mutedTextColor),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              pw.Spacer(),

              // Signatures
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Container(width: 160, height: 1, color: _borderColor),
                      pw.SizedBox(height: 4),
                      pw.Text('Staff Member Receiver Signature', style: pw.TextStyle(fontSize: 8.5, color: _mutedTextColor)),
                      pw.Text('Name: ${employee.name}', style: pw.TextStyle(fontSize: 8, color: _mutedTextColor)),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Container(width: 160, height: 1, color: _borderColor),
                      pw.SizedBox(height: 4),
                      pw.Text('Authorized Cashier / HR Approval', style: pw.TextStyle(fontSize: 8.5, color: _mutedTextColor)),
                      pw.Text('Date: ${AppDateUtils.formatDayMonthYear(DateTime.now())}', style: pw.TextStyle(fontSize: 8, color: _mutedTextColor)),
                    ],
                  ),
                ],
              ),

              pw.SizedBox(height: 12),
              pw.Center(
                child: pw.Text(
                  'This voucher serves as binding acknowledgment of salary advance disbursement.',
                  style: pw.TextStyle(fontSize: 7.5, color: _mutedTextColor),
                ),
              ),
            ],
          );
        },
      ),
    );

    return doc.save();
  }

  // ===========================================================================
  // 3. STOCK / INVENTORY TRANSACTION RECEIPT GENERATION
  // ===========================================================================

  static Future<Uint8List> generateStockReceiptPdf({
    required InventoryTransaction transaction,
    InventoryItem? item,
    String companyName = 'ATTENDANCE MANAGEMENT SYSTEM',
    String companyAddress = 'Inventory & Logistics Division',
  }) async {
    final doc = pw.Document(
      title: 'Stock_Receipt_${transaction.id}',
      author: companyName,
    );

    String actionName;
    PdfColor badgeColor;
    switch (transaction.type) {
      case InventoryTransactionType.restock:
        actionName = 'STOCK RESTOCK RECEIPT';
        badgeColor = _successColor;
        break;
      case InventoryTransactionType.issue:
        actionName = 'MATERIAL ISSUE VOUCHER';
        badgeColor = _dangerColor;
        break;
      case InventoryTransactionType.returnItem:
        actionName = 'ITEM RETURN RECEIPT';
        badgeColor = _secondaryColor;
        break;
      case InventoryTransactionType.damaged:
        actionName = 'DAMAGED SCRAP NOTE';
        badgeColor = _dangerColor;
        break;
      case InventoryTransactionType.adjustment:
        actionName = 'INVENTORY ADJUSTMENT VOUCHER';
        badgeColor = _warningColor;
        break;
    }

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Header
              pw.Container(
                padding: const pw.EdgeInsets.all(16),
                decoration: pw.BoxDecoration(
                  color: _primaryColor,
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          companyName.toUpperCase(),
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 13,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 3),
                        pw.Text(
                          companyAddress,
                          style: pw.TextStyle(
                            color: PdfColor.fromInt(0xFFCBD5E1),
                            fontSize: 9,
                          ),
                        ),
                      ],
                    ),
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: pw.BoxDecoration(
                        color: badgeColor,
                        borderRadius: pw.BorderRadius.circular(4),
                      ),
                      child: pw.Text(
                        actionName,
                        style: pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 9.5,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              pw.SizedBox(height: 16),

              // Transaction Meta
              pw.Container(
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  color: _lightBgColor,
                  borderRadius: pw.BorderRadius.circular(6),
                  border: pw.Border.all(color: _borderColor),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        _buildDetailRow('Receipt ID:', transaction.id.isNotEmpty ? transaction.id : 'TX-${transaction.date.millisecondsSinceEpoch}'),
                        pw.SizedBox(height: 4),
                        _buildDetailRow('Date & Time:', '${AppDateUtils.formatDayMonthYear(transaction.date)} at ${AppDateUtils.formatTime12(transaction.date)}'),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        _buildDetailRow('Transaction Type:', transaction.type.name.toUpperCase()),
                        pw.SizedBox(height: 4),
                        _buildDetailRow('Logged By:', transaction.recordedBy),
                      ],
                    ),
                  ],
                ),
              ),

              pw.SizedBox(height: 14),

              // Item Particulars Table
              pw.Text(
                'ITEM & MOVEMENT DETAILS',
                style: pw.TextStyle(
                  fontSize: 10.5,
                  fontWeight: pw.FontWeight.bold,
                  color: _darkTextColor,
                ),
              ),
              pw.SizedBox(height: 6),
              pw.Container(
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  borderRadius: pw.BorderRadius.circular(6),
                  border: pw.Border.all(color: _borderColor),
                ),
                child: pw.Column(
                  children: [
                    _buildDetailRow('Item Name:', transaction.itemName, isBold: true),
                    if (item != null) ...[
                      pw.SizedBox(height: 4),
                      _buildDetailRow('Item SKU / Code:', item.itemCode),
                      pw.SizedBox(height: 4),
                      _buildDetailRow('Category:', item.category),
                      pw.SizedBox(height: 4),
                      _buildDetailRow('Storage Location:', item.location),
                    ],
                    pw.SizedBox(height: 4),
                    _buildDetailRow(
                      'Transacted Quantity:',
                      '${transaction.quantity} ${item?.unit ?? "Units"}',
                      isBold: true,
                    ),
                    if (transaction.employeeName != null && transaction.employeeName!.isNotEmpty) ...[
                      pw.SizedBox(height: 4),
                      _buildDetailRow('Recipient / Origin Staff:', transaction.employeeName!),
                    ],
                    if (transaction.notes != null && transaction.notes!.isNotEmpty) ...[
                      pw.SizedBox(height: 4),
                      _buildDetailRow('Remarks / Notes:', transaction.notes!),
                    ],
                  ],
                ),
              ),

              pw.Spacer(),

              // Signatures
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Container(width: 160, height: 1, color: _borderColor),
                      pw.SizedBox(height: 4),
                      pw.Text('Storekeeper / Custodian', style: pw.TextStyle(fontSize: 8.5, color: _mutedTextColor)),
                      pw.Text('Name: ${transaction.recordedBy}', style: pw.TextStyle(fontSize: 8, color: _mutedTextColor)),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Container(width: 160, height: 1, color: _borderColor),
                      pw.SizedBox(height: 4),
                      pw.Text('Staff Receiver / Handover', style: pw.TextStyle(fontSize: 8.5, color: _mutedTextColor)),
                      pw.Text('Signature: ________________', style: pw.TextStyle(fontSize: 8, color: _mutedTextColor)),
                    ],
                  ),
                ],
              ),

              pw.SizedBox(height: 12),
              pw.Center(
                child: pw.Text(
                  'Official stock movement document. Retain for inventory audit and reconciliation.',
                  style: pw.TextStyle(fontSize: 7.5, color: _mutedTextColor),
                ),
              ),
            ],
          );
        },
      ),
    );

    return doc.save();
  }

  // ===========================================================================
  // 4. PRINTING, DOWNLOADING & SHARING UI HELPERS
  // ===========================================================================

  /// Directly downloads and saves the generated PDF to the user's Downloads folder,
  /// showing a floating SnackBar with an "OPEN FILE" action.
  static Future<String?> downloadPdfAndNotify({
    required BuildContext context,
    required Uint8List bytes,
    required String filename,
    String? title,
  }) async {
    return FileDownloadService.downloadPdfAndNotify(
      context,
      bytes: bytes,
      filename: filename,
      title: title,
    );
  }

  /// Directly saves binary PDF data to the system Downloads folder.
  static Future<String?> downloadPdf({
    required Uint8List bytes,
    required String filename,
  }) async {
    return FileDownloadService.savePdfFile(
      bytes: bytes,
      filename: filename,
    );
  }

  /// Displays the interactive export sheet with direct Download to Downloads,
  /// Print layout preview, and Native Sharing options.
  static void showPdfExportSheet({
    required BuildContext context,
    required Uint8List bytes,
    required String filename,
    required String documentTitle,
    String? documentSubtitle,
  }) {
    FileDownloadService.showPdfExportSheet(
      context,
      bytes: bytes,
      filename: filename,
      documentTitle: documentTitle,
      documentSubtitle: documentSubtitle,
    );
  }

  /// Opens the system print dialog or in-app preview with sharing capabilities.
  /// If [context] is provided, prompts the comprehensive download & print sheet.
  static Future<void> printOrSharePdf({
    required Uint8List bytes,
    required String filename,
    BuildContext? context,
    String? documentTitle,
  }) async {
    if (context != null && context.mounted) {
      showPdfExportSheet(
        context: context,
        bytes: bytes,
        filename: filename,
        documentTitle: documentTitle ?? 'PDF Document',
      );
      return;
    }

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => bytes,
      name: filename,
    );
  }

  /// Direct mobile/desktop native sharing sheet for PDF file.
  static Future<void> sharePdf({
    required Uint8List bytes,
    required String filename,
  }) async {
    await Printing.sharePdf(bytes: bytes, filename: filename);
  }

  // ===========================================================================
  // INTERNAL PDF WIDGET BUILDERS
  // ===========================================================================

  static pw.Widget _buildDetailRow(String label, String value, {bool isBold = false}) {
    return pw.Row(
      mainAxisSize: pw.MainAxisSize.min,
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        pw.Text(
          '$label ',
          style: pw.TextStyle(fontSize: 9, color: _mutedTextColor),
        ),
        pw.Text(
          value,
          style: pw.TextStyle(
            fontSize: 9,
            fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
            color: _darkTextColor,
          ),
        ),
      ],
    );
  }

  static pw.Widget _buildStatCell(
    String label,
    String value,
    PdfColor color, {
    bool isLast = false,
  }) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.symmetric(vertical: 8),
        decoration: pw.BoxDecoration(
          border: isLast ? null : pw.Border(right: pw.BorderSide(color: _borderColor)),
        ),
        child: pw.Column(
          children: [
            pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: 13,
                fontWeight: pw.FontWeight.bold,
                color: color,
              ),
            ),
            pw.SizedBox(height: 2),
            pw.Text(
              label,
              style: pw.TextStyle(
                fontSize: 7.5,
                color: _mutedTextColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static pw.Widget _buildTableRow(String label, String value, {bool isTotal = false}) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: isTotal
          ? pw.BoxDecoration(
              border: pw.Border(top: pw.BorderSide(color: _borderColor, width: 1.5)),
              color: const PdfColor.fromInt(0xFFFAFAFA),
            )
          : null,
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: 8.5,
              fontWeight: isTotal ? pw.FontWeight.bold : pw.FontWeight.normal,
              color: _darkTextColor,
            ),
          ),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 8.5,
              fontWeight: isTotal ? pw.FontWeight.bold : pw.FontWeight.normal,
              color: isTotal ? _secondaryColor : _darkTextColor,
            ),
          ),
        ],
      ),
    );
  }
}

