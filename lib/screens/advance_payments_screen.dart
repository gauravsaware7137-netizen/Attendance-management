import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/advance_payment.dart';
import '../models/employee.dart';
import '../providers/admin_provider.dart';
import '../theme/app_theme.dart';
import '../utils/date_utils.dart';
import '../widgets/advance_receipt_dialog.dart';
import '../widgets/give_advance_sheet.dart';

class AdvancePaymentsScreen extends StatefulWidget {
  final bool showAppBar;
  const AdvancePaymentsScreen({super.key, this.showAppBar = true});

  @override
  State<AdvancePaymentsScreen> createState() => _AdvancePaymentsScreenState();
}

class _AdvancePaymentsScreenState extends State<AdvancePaymentsScreen> {
  String _filterStatus = 'All'; // 'All', 'Pending', 'Settled'
  String _searchQuery = '';
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AdminProvider>();
    final advances = provider.advances;

    final filteredAdvances = (_filterStatus == 'All' && _searchQuery.isEmpty)
        ? advances
        : advances.where((adv) {
            if (_filterStatus == 'Pending' && !adv.isOutstanding) return false;
            if (_filterStatus == 'Settled' && !adv.isFullySettled) return false;

            if (_searchQuery.isNotEmpty) {
              final query = _searchQuery.toLowerCase();
              return adv.employeeName.toLowerCase().contains(query) ||
                  adv.employeeId.toLowerCase().contains(query);
            }
            return true;
          }).toList();

    final content = SafeArea(
        child: Column(
          children: [
            // 1. Clean Summary Banner
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Outstanding Due',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF64748B),
                            ),
                          ),
                          const SizedBox(height: 3),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              '₹${provider.totalOutstandingAdvances.toStringAsFixed(0)}',
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                                color: Color(0xFFD97706),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(width: 1, height: 32, color: const Color(0xFFE2E8F0)),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Given This Month',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF64748B),
                            ),
                          ),
                          const SizedBox(height: 3),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              '₹${provider.totalAdvancesDisbursedThisMonth.toStringAsFixed(0)}',
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 2. Search & Filters
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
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
                      onChanged: (val) => setState(() => _searchQuery = val.trim()),
                      style: const TextStyle(fontSize: 13.5, color: Color(0xFF0F172A)),
                      decoration: InputDecoration(
                        hintText: 'Search staff or advance...',
                        hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                        prefixIcon: const Icon(Icons.search_rounded, size: 20, color: Color(0xFF64748B)),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, size: 16, color: Color(0xFF64748B)),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  setState(() => _searchQuery = '');
                                },
                              )
                            : null,
                        isDense: true,
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(vertical: 11),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    child: Row(
                      children: [
                        _buildFilterChip('All'),
                        const SizedBox(width: 6),
                        _buildFilterChip('Pending'),
                        const SizedBox(width: 6),
                        _buildFilterChip('Settled'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            const Divider(height: 1, color: Color(0xFFF1F5F9)),

            // 3. Transactions List
            Expanded(
              child: filteredAdvances.isEmpty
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
                              child: const Icon(
                                Icons.receipt_long_rounded,
                                size: 32,
                                color: Color(0xFF2563EB),
                              ),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'No Advances Found',
                              style: TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              advances.isEmpty
                                  ? 'Tap "Give Advance" to record an advance payment.'
                                  : 'No entries matching filter.',
                              style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(18, 12, 18, 80),
                      itemCount: filteredAdvances.length,
                      itemBuilder: (context, index) {
                        final adv = filteredAdvances[index];
                        return _buildAdvanceTile(context, provider, adv);
                      },
                    ),
            ),
          ],
        ),
      );

    if (!widget.showAppBar) {
      return Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        body: content,
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Advances & Khata'),
        actions: [
          IconButton(
            tooltip: 'Give Advance',
            icon: const Icon(Icons.add_circle_outline_rounded, color: Color(0xFF2563EB), size: 22),
            onPressed: () => showGiveAdvanceDialog(context, provider),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: content,
    );
  }

  Widget _buildFilterChip(String label) {
    final isSelected = _filterStatus == label;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => setState(() => _filterStatus = label),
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
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            color: isSelected ? Colors.white : const Color(0xFF64748B),
          ),
        ),
      ),
    );
  }

  Widget _buildAdvanceTile(
    BuildContext context,
    AdminProvider provider,
    AdvancePayment adv,
  ) {
    final isSettled = adv.isFullySettled;
    final dateStr = AppDateUtils.formatDayMonthYear(adv.date);
    final emp = provider.getEmployeeById(adv.employeeId);
    final empSalary = emp?.salary ?? 0.0;
    final upcomingSalary = empSalary > 0
        ? (empSalary - adv.remainingAmount).clamp(0.0, double.infinity)
        : null;

    return Container(
      key: ValueKey(adv.id),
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
          onTap: () => _showAdvanceActionSheet(context, provider, adv),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: isSettled
                        ? const Color(0xFFECFDF5)
                        : const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(
                    isSettled
                        ? Icons.check_circle_rounded
                        : Icons.payments_rounded,
                    size: 16,
                    color: isSettled
                        ? const Color(0xFF059669)
                        : const Color(0xFFD97706),
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        adv.employeeName,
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
                        '$dateStr • ${adv.paymentMode.name.toUpperCase()}',
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: Color(0xFF64748B),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (upcomingSalary != null && !isSettled)
                        Padding(
                          padding: const EdgeInsets.only(top: 1.5),
                          child: Text(
                            'Upcoming salary payout: ₹${upcomingSalary.toStringAsFixed(0)}',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF059669),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '₹${adv.remainingAmount.toStringAsFixed(0)}',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        color: isSettled
                            ? const Color(0xFF059669)
                            : const Color(0xFFD97706),
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      isSettled
                          ? 'Settled'
                          : 'of ₹${adv.amount.toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF94A3B8),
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

  void _showAdvanceActionSheet(
    BuildContext context,
    AdminProvider provider,
    AdvancePayment adv,
  ) {
    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                adv.employeeName,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 2),
              Text(
                'Advance: ₹${adv.amount.toStringAsFixed(0)} • Due: ₹${adv.remainingAmount.toStringAsFixed(0)}',
                style: const TextStyle(fontSize: 13, color: AppTheme.textMuted),
              ),
              const Divider(height: 20),

              // Share Receipt Action
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.share_outlined, color: AppTheme.primary),
                title: const Text('Share Receipt (WhatsApp / SMS)', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  final targetEmp = provider.getEmployeeById(adv.employeeId) ??
                      Employee.placeholder(
                        id: adv.employeeId,
                        name: adv.employeeName,
                        createdAt: adv.date,
                      );
                  showAdvanceReceiptDialog(context: context, employee: targetEmp, payment: adv);
                },
              ),

              // Deduct / Settle Action
              if (!adv.isFullySettled)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.payments_outlined, color: AppTheme.success),
                  title: const Text('Deduct / Settle From Salary', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    _showSettleDialog(context, provider, adv);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSettleDialog(
    BuildContext context,
    AdminProvider provider,
    AdvancePayment adv,
  ) {
    final deductCtrl = TextEditingController(text: adv.remainingAmount.toStringAsFixed(0));
    final noteCtrl = TextEditingController(text: 'Deducted from monthly salary');

    showDialog(
      context: context,
      builder: (dlgCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Settle Advance: ${adv.employeeName}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Current balance due: ₹${adv.remainingAmount.toStringAsFixed(0)}', style: const TextStyle(fontSize: 12.5, color: AppTheme.textMuted)),
            const SizedBox(height: 12),
            const Text('Deduction Amount (₹)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5)),
            const SizedBox(height: 4),
            TextField(controller: deductCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(isDense: true)),
            const SizedBox(height: 10),
            const Text('Note', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5)),
            const SizedBox(height: 4),
            TextField(controller: noteCtrl, decoration: const InputDecoration(isDense: true)),
          ],
        ),
        actions: [
          TextButton(onPressed: () { deductCtrl.dispose(); noteCtrl.dispose(); Navigator.pop(dlgCtx); }, child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final amt = double.tryParse(deductCtrl.text.trim());
              if (amt == null || amt <= 0) return;
              final n = noteCtrl.text.trim().isEmpty ? null : noteCtrl.text.trim();
              deductCtrl.dispose();
              noteCtrl.dispose();
              Navigator.pop(dlgCtx);
              await provider.settleAdvancePayment(advanceId: adv.id, deductAmount: amt, notes: n, payrollMonth: AppDateUtils.formatPayrollMonth(DateTime.now()));
            },
            child: const Text('Confirm Settle'),
          ),
        ],
      ),
    );
  }
}
