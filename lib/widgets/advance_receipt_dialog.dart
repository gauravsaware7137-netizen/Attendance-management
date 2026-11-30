import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/advance_payment.dart';
import '../models/employee.dart';
import '../providers/admin_provider.dart';
import '../services/pdf_export_service.dart';
import '../theme/app_theme.dart';
import '../utils/date_utils.dart';

class AdvanceReceiptHelper {
  static String formatAdvanceMessage({
    required String employeeName,
    required String employeeId,
    required double amount,
    required double remainingBalance,
    required DateTime date,
    required String paymentMode,
    String? notes,
    double? baseSalary,
  }) {
    final dateStr = AppDateUtils.formatReceiptDate(date);
    final buffer = StringBuffer();
    buffer.writeln('📋 *SALARY ADVANCE RECEIPT*');
    buffer.writeln('-----------------------------------');
    buffer.writeln('Dear $employeeName (ID: $employeeId),');
    buffer.writeln('An advance payment of ₹${amount.toStringAsFixed(0)} has been disbursed against your salary.');
    buffer.writeln('');
    buffer.writeln('• Date: $dateStr');
    buffer.writeln('• Mode: $paymentMode');
    buffer.writeln('• Advance Balance: ₹${remainingBalance.toStringAsFixed(0)}');
    if (baseSalary != null && baseSalary > 0) {
      final upcomingPayment = (baseSalary - remainingBalance).clamp(0.0, double.infinity);
      buffer.writeln('• Monthly Base Salary: ₹${baseSalary.toStringAsFixed(0)}');
      buffer.writeln('• Advance Deduction: -₹${remainingBalance.toStringAsFixed(0)}');
      buffer.writeln('• Next Upcoming Payment: ₹${upcomingPayment.toStringAsFixed(0)}');
    }
    if (notes != null && notes.isNotEmpty) {
      buffer.writeln('• Remarks: $notes');
    }
    buffer.writeln('-----------------------------------');
    buffer.writeln('Please retain this receipt for your payroll records.');
    buffer.writeln('- Management');
    return buffer.toString();
  }
}

void showAdvanceReceiptDialog({
  required BuildContext context,
  required Employee employee,
  required AdvancePayment payment,
}) {
  String modeText = 'Cash';
  if (payment.paymentMode == PaymentMode.upi) {
    modeText = 'UPI / Online';
  } else if (payment.paymentMode == PaymentMode.bankTransfer) {
    modeText = 'Bank Transfer';
  }

  final receiptMessage = AdvanceReceiptHelper.formatAdvanceMessage(
    employeeName: employee.name,
    employeeId: employee.employeeId,
    amount: payment.amount,
    remainingBalance: payment.remainingAmount,
    date: payment.date,
    paymentMode: modeText,
    notes: payment.notes,
    baseSalary: employee.salary,
  );

  showDialog(
    context: context,
    builder: (dlgCtx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppTheme.success.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.check_circle_rounded, color: AppTheme.success, size: 22),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Advance Recorded',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppTheme.textDark),
                ),
                Text(
                  'Send confirmation to employee',
                  style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Employee info badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.phone_android_rounded, size: 16, color: AppTheme.primaryBlue),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      employee.phone.isNotEmpty
                          ? 'Phone: ${employee.phone}'
                          : 'No phone number saved for ${employee.name}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: employee.phone.isNotEmpty ? AppTheme.textDark : AppTheme.textMuted,
                      ),
                    ),
                  ),
                  if (employee.phone.isNotEmpty)
                    InkWell(
                      onTap: () async {
                        await Clipboard.setData(ClipboardData(text: employee.phone));
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Phone number ${employee.phone} copied!'),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        }
                      },
                      child: const Padding(
                        padding: EdgeInsets.all(4.0),
                        child: Icon(Icons.copy_rounded, size: 14, color: Color(0xFF64748B)),
                      ),
                    ),
                ],
              ),
            ),
            if (employee.salary > 0) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFBBF7D0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.account_balance_wallet_rounded, size: 16, color: Color(0xFF166534)),
                        const SizedBox(width: 6),
                        const Expanded(
                          child: Text(
                            'Upcoming Salary Payment',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF166534),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '₹${((employee.salary - payment.remainingAmount).clamp(0.0, double.infinity)).toStringAsFixed(0)}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF15803D),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Base salary ₹${employee.salary.toStringAsFixed(0)} − advance ₹${payment.remainingAmount.toStringAsFixed(0)} = ₹${((employee.salary - payment.remainingAmount).clamp(0.0, double.infinity)).toStringAsFixed(0)} payable in next upcoming payment.',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF15803D),
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),

            // Message Preview Box
            const Text(
              'Message Preview (WhatsApp / SMS):',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textDark),
            ),
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFCBD5E1)),
              ),
              child: Text(
                receiptMessage,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 11.5,
                  height: 1.4,
                  color: Color(0xFF1E293B),
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dlgCtx),
          child: const Text('Close'),
        ),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFFDC2626),
            side: const BorderSide(color: Color(0xFFFCA5A5)),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          icon: const Icon(Icons.picture_as_pdf_rounded, size: 16),
          label: const Text(
            'PDF RECEIPT',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
          onPressed: () async {
            String compName = 'ATTENDANCE MANAGEMENT SYSTEM';
            String compAddr = 'Executive Office • Corporate Headquarters';
            try {
              final prov = context.read<AdminProvider>();
              compName = prov.companyName;
              compAddr = prov.companyAddress;
            } catch (_) {}

            final pdfBytes = await PdfExportService.generateAdvanceReceiptPdf(
              employee: employee,
              payment: payment,
              companyName: compName,
              companyAddress: compAddr,
            );
            final filename = 'Advance_Receipt_${employee.name.replaceAll(' ', '_')}_${payment.id}.pdf';
            if (context.mounted) {
              PdfExportService.showPdfExportSheet(
                context: context,
                bytes: pdfBytes,
                filename: filename,
                documentTitle: 'Salary Advance Receipt',
                documentSubtitle: '${employee.name} • Amount: ₹${payment.amount.toStringAsFixed(0)}',
              );
            }
          },
        ),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF25D366), // WhatsApp Green
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          icon: const Icon(Icons.copy_rounded, size: 16),
          label: const Text(
            'COPY MESSAGE',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: receiptMessage));
            if (context.mounted) {
              Navigator.pop(dlgCtx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Receipt message copied! Ready to paste and send to ${employee.name} on WhatsApp or SMS.',
                  ),
                  backgroundColor: AppTheme.success,
                  duration: const Duration(seconds: 4),
                ),
              );
            }
          },
        ),
      ],
    ),
  );
}
