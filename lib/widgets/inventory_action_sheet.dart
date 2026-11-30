import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/employee.dart';
import '../models/inventory_item.dart';
import '../providers/admin_provider.dart';
import '../services/pdf_export_service.dart';
import '../theme/app_theme.dart';

enum InventoryActionType {
  restock,
  issue,
  returnItem,
}

void showInventoryActionSheet({
  required BuildContext context,
  required InventoryItem item,
  required InventoryActionType actionType,
}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) => _InventoryActionSheet(
      item: item,
      actionType: actionType,
    ),
  );
}

class _InventoryActionSheet extends StatefulWidget {
  final InventoryItem item;
  final InventoryActionType actionType;

  const _InventoryActionSheet({
    required this.item,
    required this.actionType,
  });

  @override
  State<_InventoryActionSheet> createState() => _InventoryActionSheetState();
}

class _InventoryActionSheetState extends State<_InventoryActionSheet> {
  final TextEditingController _qtyCtrl = TextEditingController(text: '1');
  final TextEditingController _notesCtrl = TextEditingController();
  Employee? _selectedEmployee;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final provider = context.read<AdminProvider>();
    if (provider.employees.isNotEmpty) {
      _selectedEmployee = provider.employees.first;
    }
  }

  @override
  void dispose() {
    _qtyCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  String get _title {
    switch (widget.actionType) {
      case InventoryActionType.restock:
        return 'Restock Item';
      case InventoryActionType.issue:
        return 'Issue to Staff';
      case InventoryActionType.returnItem:
        return 'Return from Staff';
    }
  }

  String get _buttonText {
    switch (widget.actionType) {
      case InventoryActionType.restock:
        return 'CONFIRM RESTOCK';
      case InventoryActionType.issue:
        return 'ISSUE TO STAFF';
      case InventoryActionType.returnItem:
        return 'RETURN INTO STOCK';
    }
  }

  Future<void> _handleConfirm() async {
    final qty = int.tryParse(_qtyCtrl.text.trim()) ?? 0;
    if (qty <= 0) {
      setState(() => _errorMessage = 'Please enter a valid quantity greater than 0.');
      return;
    }

    if (widget.actionType == InventoryActionType.issue) {
      if (_selectedEmployee == null) {
        setState(() => _errorMessage = 'Please select a staff member to issue this item to.');
        return;
      }
      if (qty > widget.item.quantity) {
        setState(() => _errorMessage = 'Cannot issue $qty ${widget.item.unit}. Only ${widget.item.quantity} available in stock.');
        return;
      }
    }

    if (widget.actionType == InventoryActionType.returnItem) {
      if (_selectedEmployee == null) {
        setState(() => _errorMessage = 'Please select a staff member returning this item.');
        return;
      }
      if (widget.item.assignedCount > 0 && qty > widget.item.assignedCount) {
        setState(() => _errorMessage = 'Cannot return $qty ${widget.item.unit}. Only ${widget.item.assignedCount} currently assigned out.');
        return;
      }
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final provider = context.read<AdminProvider>();
    final notes = _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim();

    try {
      if (widget.actionType == InventoryActionType.restock) {
        await provider.restockInventoryItem(
          itemId: widget.item.id,
          quantity: qty,
          notes: notes,
        );
      } else if (widget.actionType == InventoryActionType.issue) {
        await provider.issueInventoryItem(
          itemId: widget.item.id,
          employeeId: _selectedEmployee!.id,
          employeeName: _selectedEmployee!.name,
          quantity: qty,
          notes: notes,
        );
      } else if (widget.actionType == InventoryActionType.returnItem) {
        await provider.returnInventoryItem(
          itemId: widget.item.id,
          employeeId: _selectedEmployee!.id,
          employeeName: _selectedEmployee!.name,
          quantity: qty,
          notes: notes,
        );
      }

      if (!mounted) return;
      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.actionType == InventoryActionType.restock
                ? 'Added $qty ${widget.item.unit} to stock.'
                : (widget.actionType == InventoryActionType.issue
                    ? 'Issued $qty ${widget.item.unit} to ${_selectedEmployee?.name}.'
                    : 'Returned $qty ${widget.item.unit} from ${_selectedEmployee?.name}.'),
          ),
          backgroundColor: AppTheme.success,
          duration: const Duration(seconds: 4),
          action: SnackBarAction(
            label: 'PDF RECEIPT',
            textColor: Colors.white,
            onPressed: () async {
              final tx = provider.inventoryTransactions.firstWhere(
                (t) => t.itemId == widget.item.id,
                orElse: () => InventoryTransaction(
                  id: 'TX-${DateTime.now().millisecondsSinceEpoch}',
                  itemId: widget.item.id,
                  itemName: widget.item.name,
                  type: widget.actionType == InventoryActionType.restock
                      ? InventoryTransactionType.restock
                      : (widget.actionType == InventoryActionType.issue
                          ? InventoryTransactionType.issue
                          : InventoryTransactionType.returnItem),
                  quantity: qty,
                  employeeId: _selectedEmployee?.id,
                  employeeName: _selectedEmployee?.name,
                  date: DateTime.now(),
                  notes: notes,
                  createdAt: DateTime.now(),
                ),
              );
              final pdfBytes = await PdfExportService.generateStockReceiptPdf(
                transaction: tx,
                item: widget.item,
              );
              if (context.mounted) {
                PdfExportService.showPdfExportSheet(
                  context: context,
                  bytes: pdfBytes,
                  filename: 'Stock_Receipt_${tx.id}.pdf',
                  documentTitle: 'Stock Receipt • ${widget.item.name}',
                  documentSubtitle: 'Tx #${tx.id} • ${tx.type.name.toUpperCase()} ${tx.quantity} ${widget.item.unit}',
                );
              }
            },
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _errorMessage = 'Operation failed: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final provider = context.watch<AdminProvider>();
    final employees = provider.employees;

    return Container(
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

            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: widget.actionType == InventoryActionType.restock
                          ? AppTheme.successBg
                          : (widget.actionType == InventoryActionType.issue
                              ? AppTheme.primaryLight
                              : AppTheme.infoBg),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      widget.actionType == InventoryActionType.restock
                          ? Icons.add_circle_outline_rounded
                          : (widget.actionType == InventoryActionType.issue
                              ? Icons.assignment_ind_outlined
                              : Icons.assignment_return_outlined),
                      color: widget.actionType == InventoryActionType.restock
                          ? AppTheme.success
                          : (widget.actionType == InventoryActionType.issue
                              ? AppTheme.primary
                              : AppTheme.info),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _title,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                            color: AppTheme.textDark,
                          ),
                        ),
                        Text(
                          '${widget.item.name} (${widget.item.itemCode}) • In Stock: ${widget.item.quantity} ${widget.item.unit}',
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

            // Form
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_errorMessage != null) ...[
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.dangerBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppTheme.danger.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline_rounded, color: AppTheme.danger, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: const TextStyle(fontSize: 12.5, color: AppTheme.dangerText, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  // Staff Picker (Only for Issue and Return)
                  if (widget.actionType != InventoryActionType.restock) ...[
                    const Text(
                      'Staff Member *',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppTheme.textDark),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.borderSubtle),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedEmployee?.id,
                          isExpanded: true,
                          icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppTheme.primary),
                          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppTheme.textDark),
                          items: employees.map((emp) {
                            return DropdownMenuItem<String>(
                              value: emp.id,
                              child: Text('${emp.name} (${emp.employeeId} - ${emp.department})'),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _selectedEmployee = provider.getEmployeeById(val));
                            }
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  // Quantity
                  Text(
                    'Quantity (${widget.item.unit}) *',
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppTheme.textDark),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _qtyCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      hintText: '1',
                      prefixIcon: const Icon(Icons.numbers_rounded, size: 18),
                      suffixText: widget.item.unit,
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Notes
                  const Text(
                    'Remarks / Serial Number / Condition',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppTheme.textDark),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _notesCtrl,
                    decoration: const InputDecoration(
                      hintText: 'Optional notes (e.g. Serial #SN8901, good condition)...',
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Submit Button
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: widget.actionType == InventoryActionType.restock
                            ? AppTheme.success
                            : AppTheme.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: _isSubmitting ? null : _handleConfirm,
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : Text(
                              _buttonText,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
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
