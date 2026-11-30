import 'package:flutter/material.dart';
import '../models/advance_payment.dart';
import '../models/employee.dart';
import '../providers/admin_provider.dart';
import '../theme/app_theme.dart';
import '../utils/date_utils.dart';
import 'advance_receipt_dialog.dart';

void showGiveAdvanceDialog(
  BuildContext context,
  AdminProvider provider, {
  Employee? preselectedEmployee,
}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) => _GiveAdvanceSheet(
      parentContext: context,
      provider: provider,
      preselectedEmployee: preselectedEmployee,
    ),
  );
}

class _GiveAdvanceSheet extends StatefulWidget {
  final BuildContext parentContext;
  final AdminProvider provider;
  final Employee? preselectedEmployee;

  const _GiveAdvanceSheet({
    required this.parentContext,
    required this.provider,
    this.preselectedEmployee,
  });

  @override
  State<_GiveAdvanceSheet> createState() => _GiveAdvanceSheetState();
}

class _GiveAdvanceSheetState extends State<_GiveAdvanceSheet> {
  Employee? _selectedEmployee;
  late final TextEditingController _amountCtrl;
  late final TextEditingController _notesCtrl;
  DateTime _selectedDate = DateTime.now();
  PaymentMode _paymentMode = PaymentMode.cash;

  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _amountCtrl = TextEditingController();
    _amountCtrl.addListener(() {
      if (mounted) setState(() {});
    });
    _notesCtrl = TextEditingController();

    _selectedEmployee = widget.preselectedEmployee;
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleDisburse() async {
    final emp = _selectedEmployee;
    if (emp == null) {
      setState(() => _errorMessage = 'Please select a staff member from the dropdown.');
      return;
    }

    final rawAmount = _amountCtrl.text.trim();
    final amount = double.tryParse(rawAmount);
    if (amount == null || amount <= 0) {
      setState(() => _errorMessage = 'Please enter a valid advance amount.');
      return;
    }

    setState(() {
      _errorMessage = null;
      _isSubmitting = true;
    });

    try {
      final currentBalance = widget.provider.getEmployeeOutstandingAdvance(emp.id);
      final savedPayment = await widget.provider.recordAdvancePayment(
        employee: emp,
        amount: amount,
        paymentMode: _paymentMode,
        date: _selectedDate,
        notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      );

      if (mounted) {
        Navigator.pop(context);
        if (widget.parentContext.mounted) {
          if (emp.salary > 0) {
            final totalAdv = currentBalance + amount;
            final upcomingPayment = (emp.salary - totalAdv).clamp(0.0, double.infinity);
            ScaffoldMessenger.of(widget.parentContext).showSnackBar(
              SnackBar(
                content: Text(
                  'Advance of ₹${amount.toStringAsFixed(0)} recorded. Next upcoming salary payable for ${emp.name} is ₹${upcomingPayment.toStringAsFixed(0)} (₹${emp.salary.toStringAsFixed(0)} - ₹${totalAdv.toStringAsFixed(0)}).',
                ),
                backgroundColor: AppTheme.primaryDark,
                duration: const Duration(seconds: 4),
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
          showAdvanceReceiptDialog(
            context: widget.parentContext,
            employee: emp,
            payment: savedPayment,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _errorMessage = 'Failed to record advance: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final screenHeight = MediaQuery.of(context).size.height;

    final resolvedSelectedEmployee = _selectedEmployee != null
        ? widget.provider.getEmployeeById(_selectedEmployee!.id)
        : null;

    final currentBalance = resolvedSelectedEmployee != null
        ? widget.provider.getEmployeeOutstandingAdvance(resolvedSelectedEmployee.id)
        : 0.0;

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
                            color: AppTheme.warning.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.payments_rounded,
                            color: AppTheme.warning,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'Give Advance Payment',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 17,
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

            // Scrollable Content
            Flexible(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Error message if any
                    if (_errorMessage != null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: AppTheme.dangerBg,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppTheme.danger.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline_rounded,
                                color: AppTheme.danger, size: 16),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _errorMessage!,
                                style: const TextStyle(
                                  color: AppTheme.danger,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    // Employee Selector
                    const Text('Select Employee *',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppTheme.textDark)),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.borderSubtle),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<Employee>(
                          isExpanded: true,
                          value: resolvedSelectedEmployee,
                          hint: const Text(
                            'Select staff member...',
                            style: TextStyle(
                              color: AppTheme.textMuted,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          items: widget.provider.employees.map((emp) {
                            return DropdownMenuItem<Employee>(
                              value: emp,
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 14,
                                    backgroundColor: AppTheme.primaryBlue.withValues(alpha: 0.12),
                                    child: Text(
                                      emp.avatarInitials,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: AppTheme.primaryBlue,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      '${emp.name} (${emp.employeeId})',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _selectedEmployee = val);
                            }
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Outstanding Balance Info Banner
                    if (_selectedEmployee != null) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: currentBalance > 0
                              ? const Color(0xFFFFFBEB)
                              : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: currentBalance > 0
                                ? const Color(0xFFFDE68A)
                                : const Color(0xFFE2E8F0),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.account_balance_wallet_outlined,
                                    size: 16,
                                    color: currentBalance > 0
                                        ? const Color(0xFFD97706)
                                        : AppTheme.textMuted,
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      'Current Advance Balance:',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: currentBalance > 0
                                            ? const Color(0xFF92400E)
                                            : AppTheme.textMuted,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '₹${currentBalance.toStringAsFixed(0)}',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: currentBalance > 0
                                    ? const Color(0xFFB45309)
                                    : AppTheme.textDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],

                    // Advance Amount
                    const Text('Advance Amount (₹) *',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppTheme.textDark)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _amountCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      textInputAction: TextInputAction.next,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textDark),
                      decoration: const InputDecoration(
                        hintText: 'Enter advance amount',
                        prefixIcon: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          child: Text(
                            '₹',
                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.primaryBlue),
                          ),
                        ),
                        prefixIconConstraints: BoxConstraints(minWidth: 0, minHeight: 0),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Upcoming Salary Deduction Notice Card
                    if (resolvedSelectedEmployee != null)
                      _buildUpcomingSalaryAdjustmentCard(resolvedSelectedEmployee, currentBalance),

                    // Payment Method Chips
                    const Text('Payment Method',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppTheme.textDark)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _buildModeChip(PaymentMode.cash, '💵 Cash'),
                        const SizedBox(width: 8),
                        _buildModeChip(PaymentMode.upi, '📱 UPI / GPay'),
                        const SizedBox(width: 8),
                        _buildModeChip(PaymentMode.bankTransfer, '🏦 Bank Transfer'),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Date Picker
                    const Text('Disbursement Date',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppTheme.textDark)),
                    const SizedBox(height: 6),
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _selectedDate,
                          firstDate: DateTime(2025),
                          lastDate: DateTime(2030),
                        );
                        if (picked != null) {
                          setState(() => _selectedDate = picked);
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.borderSubtle),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.calendar_today_rounded, size: 16, color: AppTheme.primaryBlue),
                                const SizedBox(width: 8),
                                Text(
                                  AppDateUtils.formatFullDateHeader(_selectedDate),
                                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                ),
                              ],
                            ),
                            const Icon(Icons.arrow_drop_down, color: AppTheme.textMuted),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Notes / Reason
                    const Text('Reason / Remarks (Optional)',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppTheme.textDark)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _notesCtrl,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _handleDisburse(),
                      decoration: const InputDecoration(
                        hintText: 'Medical, festival, travel advance...',
                        prefixIcon: Icon(Icons.notes_rounded, size: 20),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),

            // Pinned Sticky Footer Button
            SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    top: BorderSide(color: Color(0xFFE2E8F0), width: 1.0),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 8,
                      offset: Offset(0, -2),
                    ),
                  ],
                ),
                child: SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryBlue,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: _isSubmitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : const Icon(Icons.check_circle_rounded, size: 20),
                    label: Text(
                      _isSubmitting ? 'RECORDING...' : 'RECORD ADVANCE PAYMENT',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                    ),
                    onPressed: _isSubmitting ? null : _handleDisburse,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModeChip(PaymentMode mode, String label) {
    final isSelected = _paymentMode == mode;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _paymentMode = mode),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: isSelected
                ? AppTheme.primaryBlue.withValues(alpha: 0.12)
                : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? AppTheme.primaryBlue : AppTheme.borderSubtle,
              width: isSelected ? 1.5 : 1.0,
            ),
          ),
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? AppTheme.primaryBlue : AppTheme.textDark,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUpcomingSalaryAdjustmentCard(
    Employee employee,
    double currentBalance,
  ) {
    final enteredAmount = double.tryParse(_amountCtrl.text.trim()) ?? 0.0;
    final hasEnteredAmount = enteredAmount > 0;
    final totalAdvance = currentBalance + enteredAmount;
    final hasSalary = employee.salary > 0;

    if (!hasSalary) {
      return Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          children: [
            const Icon(Icons.info_outline_rounded, size: 16, color: AppTheme.textMuted),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Base salary not set for ${employee.name}. Set salary in employee profile to enable upcoming payment deduction preview.',
                style: const TextStyle(fontSize: 11.5, color: AppTheme.textMuted, height: 1.3),
              ),
            ),
          ],
        ),
      );
    }

    final upcomingPayable = (employee.salary - totalAdvance).clamp(0.0, double.infinity);
    final isOverAdvance = totalAdvance > employee.salary;
    final excessAdvance = isOverAdvance ? (totalAdvance - employee.salary) : 0.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isOverAdvance ? const Color(0xFFFEF2F2) : const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isOverAdvance ? const Color(0xFFFECACA) : const Color(0xFFBBF7D0),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: isOverAdvance
                      ? AppTheme.danger.withValues(alpha: 0.12)
                      : AppTheme.success.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  isOverAdvance ? Icons.warning_amber_rounded : Icons.calculate_rounded,
                  size: 16,
                  color: isOverAdvance ? AppTheme.danger : AppTheme.success,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Upcoming Salary Adjustment Notice',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: isOverAdvance ? AppTheme.danger : const Color(0xFF166534),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: isOverAdvance ? const Color(0xFFFEE2E2) : const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  hasEnteredAmount ? 'Live Calculation' : 'Payroll Preview',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: isOverAdvance ? AppTheme.danger : const Color(0xFF15803D),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Breakdown Row
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isOverAdvance ? const Color(0xFFFCA5A5) : const Color(0xFF86EFAC),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Base Salary', style: TextStyle(fontSize: 11, color: AppTheme.textMuted)),
                    const SizedBox(height: 2),
                    Text(
                      '₹${employee.salary.toStringAsFixed(0)}',
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: AppTheme.textDark),
                    ),
                  ],
                ),
                const Text('−', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textMuted)),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      currentBalance > 0 ? 'Total Advance' : 'Advance',
                      style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '₹${totalAdvance.toStringAsFixed(0)}',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                        color: isOverAdvance ? AppTheme.danger : const Color(0xFFD97706),
                      ),
                    ),
                  ],
                ),
                const Text('=', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textMuted)),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text('Next Payment', style: TextStyle(fontSize: 11, color: AppTheme.textMuted)),
                    const SizedBox(height: 2),
                    Text(
                      '₹${upcomingPayable.toStringAsFixed(0)}',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: isOverAdvance ? AppTheme.danger : const Color(0xFF15803D),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Admin notification explanation
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                isOverAdvance ? Icons.error_outline_rounded : Icons.info_outline_rounded,
                size: 15,
                color: isOverAdvance ? AppTheme.danger : const Color(0xFF15803D),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  isOverAdvance
                      ? 'Total advance ₹${totalAdvance.toStringAsFixed(0)} exceeds monthly salary ₹${employee.salary.toStringAsFixed(0)}. Next upcoming salary payout will be ₹0, and remaining ₹${excessAdvance.toStringAsFixed(0)} will carry over to future months.'
                      : (hasEnteredAmount
                          ? 'Taking ₹${enteredAmount.toStringAsFixed(0)} advance against ${employee.name}\'s ₹${employee.salary.toStringAsFixed(0)} salary will leave ₹${upcomingPayable.toStringAsFixed(0)} payable in the next upcoming salary payment.'
                          : 'Enter an advance amount above to calculate exact upcoming net salary payout for ${employee.name}.'),
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1.35,
                    fontWeight: FontWeight.w500,
                    color: isOverAdvance ? AppTheme.danger : const Color(0xFF166534),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
