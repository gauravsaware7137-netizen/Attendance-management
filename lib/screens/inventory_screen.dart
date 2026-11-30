import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/inventory_item.dart';
import '../providers/admin_provider.dart';
import '../services/pdf_export_service.dart';
import '../theme/app_theme.dart';
import '../utils/date_utils.dart';
import '../widgets/add_edit_inventory_item_sheet.dart';
import '../widgets/inventory_action_sheet.dart';
import '../widgets/stock_report_download_sheet.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  bool _showSearch = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  IconData _getCategoryIcon(String category) {
    final cat = category.toLowerCase();
    if (cat.contains('it') ||
        cat.contains('electronic') ||
        cat.contains('device') ||
        cat.contains('computer')) {
      return Icons.devices_rounded;
    }
    if (cat.contains('tool') ||
        cat.contains('equipment') ||
        cat.contains('machine')) {
      return Icons.build_rounded;
    }
    if (cat.contains('safety') ||
        cat.contains('uniform') ||
        cat.contains('gear') ||
        cat.contains('wear')) {
      return Icons.health_and_safety_rounded;
    }
    if (cat.contains('office') ||
        cat.contains('stationery') ||
        cat.contains('supply')) {
      return Icons.drive_file_rename_outline_rounded;
    }
    if (cat.contains('raw') || cat.contains('material')) {
      return Icons.category_rounded;
    }
    return Icons.inventory_2_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AdminProvider>();
    final totalItems = provider.totalInventoryItemsCount;
    final lowStockCount = provider.lowStockItemsCount;
    final assignedCount = provider.totalAssignedItemsCount;
    final stockValue = provider.totalInventoryStockValue;
    final items = provider.filteredInventoryItems;
    final categories = provider.inventoryCategories;
    final activeCategory = provider.inventoryCategoryFilter;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: _showSearch
            ? TextField(
                controller: _searchCtrl,
                autofocus: true,
                style: const TextStyle(fontSize: 15, color: AppTheme.textDark),
                decoration: InputDecoration(
                  hintText: 'Search items, SKU, location...',
                  hintStyle: const TextStyle(color: AppTheme.textMuted, fontSize: 14),
                  border: InputBorder.none,
                  prefixIcon: const Icon(Icons.search_rounded, size: 20, color: AppTheme.primary),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.clear_rounded, size: 18),
                    onPressed: () {
                      _searchCtrl.clear();
                      provider.setInventorySearchQuery('');
                      setState(() => _showSearch = false);
                    },
                  ),
                ),
                onChanged: (val) => provider.setInventorySearchQuery(val),
              )
            : const Text('Stock Management'),
        actions: [
          if (!_showSearch) ...[
            IconButton(
              icon: const Icon(Icons.file_download_outlined, color: AppTheme.textDark),
              tooltip: 'Download stock report',
              onPressed: () => showStockReportDownloadSheet(context, provider),
            ),
            IconButton(
              icon: const Icon(Icons.search_rounded, color: AppTheme.textDark),
              tooltip: 'Search stock',
              onPressed: () => setState(() => _showSearch = true),
            ),
          ],
        ],
      ),
      body: _buildCatalogTab(
        context,
        provider,
        items,
        categories,
        activeCategory,
        totalItems,
        lowStockCount,
        assignedCount,
        stockValue,
      ),
    );
  }

  Widget _buildCatalogTab(
    BuildContext context,
    AdminProvider provider,
    List<InventoryItem> items,
    List<String> categories,
    String activeCategory,
    int totalItems,
    int lowStockCount,
    int assignedCount,
    double stockValue,
  ) {
    final allTransactions =
        List<InventoryTransaction>.from(provider.inventoryTransactions)
          ..sort((a, b) => b.date.compareTo(a.date));

    final primaryId = provider.stockItem.id;
    final otherItems = items
        .where((item) =>
            item.id != primaryId &&
            item.itemCode != provider.stockItem.itemCode)
        .toList();

    return ListView(
      padding: const EdgeInsets.only(bottom: 80),
      children: [
        // Dedicated Stock Hub Hero Card
        _buildPrimaryStockHeroCard(context, provider),

        // If other non-primary items exist (e.g. for multi-item / test compatibility)
        if (otherItems.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Column(
              children: otherItems
                  .map((item) => _buildItemCard(context, provider, item))
                  .toList(),
            ),
          ),

        // Stock History Section directly under the card
        _buildStockHistorySection(context, allTransactions),
      ],
    );
  }

  Widget _buildStockHistorySection(
    BuildContext context,
    List<InventoryTransaction> transactions,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: AppTheme.primaryLight,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(
                  Icons.history_rounded,
                  size: 15,
                  color: AppTheme.primary,
                ),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'STOCK HISTORY (ADD / REDUCE)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                    color: Color(0xFF475569),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Text(
                  '${transactions.length} records',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF64748B),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // If empty: clean informative zero-state card
          if (transactions.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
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
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: const BoxDecoration(
                      color: Color(0xFFF1F5F9),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.receipt_long_outlined,
                      size: 24,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'No Stock History Yet',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    'Every time you tap + ADD STOCK or - REDUCE STOCK above, customer names, stock quantities, dates, and times will be tracked here.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF64748B),
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            )
          else
            // All transactions listed chronologically
            Column(
              children: transactions
                  .map((tx) => _buildTransactionCard(context, tx))
                  .toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildItemCard(BuildContext context, AdminProvider provider, InventoryItem item) {
    Color statusColor;
    String statusText;
    Color statusBg;

    if (item.isOutOfStock) {
      statusColor = AppTheme.danger;
      statusText = 'Out of Stock';
      statusBg = AppTheme.dangerBg;
    } else if (item.isLowStock) {
      statusColor = AppTheme.warning;
      statusText = 'Low Stock (${item.quantity} left)';
      statusBg = AppTheme.warningBg;
    } else {
      statusColor = AppTheme.success;
      statusText = 'In Stock (${item.quantity} ${item.unit})';
      statusBg = AppTheme.successBg;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: item.isLowStock || item.isOutOfStock
              ? statusColor.withValues(alpha: 0.4)
              : AppTheme.borderSubtle,
        ),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Row: Item Code & Category & Status Badge
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    item.itemCode,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textSecondary,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _getCategoryIcon(item.category),
                        size: 13,
                        color: AppTheme.textMuted,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          item.category,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppTheme.textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: statusBg,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    statusText,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: statusColor,
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert_rounded, size: 18, color: AppTheme.textMuted),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onSelected: (val) async {
                    if (val == 'edit') {
                      showAddEditInventoryItemSheet(context, itemToEdit: item);
                    } else if (val == 'delete') {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Delete Item'),
                          content: Text('Are you sure you want to remove "${item.name}" from inventory?'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.danger, foregroundColor: Colors.white),
                              onPressed: () => Navigator.pop(ctx, true),
                              child: const Text('Delete'),
                            ),
                          ],
                        ),
                      );
                      if (confirm == true) {
                        await provider.deleteInventoryItem(item.id);
                      }
                    }
                  },
                  itemBuilder: (ctx) => [
                    const PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit_outlined, size: 16), SizedBox(width: 8), Text('Edit')])),
                    const PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete_outline_rounded, size: 16, color: Colors.red), SizedBox(width: 8), Text('Delete', style: TextStyle(color: Colors.red))])),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Item Name & Location
            Text(
              item.name,
              style: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                color: AppTheme.textDark,
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.location_on_outlined, size: 14, color: AppTheme.textMuted),
                const SizedBox(width: 4),
                Text(
                  item.location,
                  style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                ),
                if (item.unitPrice > 0) ...[
                  const Text(' • ', style: TextStyle(color: AppTheme.textMuted)),
                  Text(
                    '₹${item.unitPrice.toStringAsFixed(0)} / ${item.unit}',
                    style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary, fontWeight: FontWeight.w600),
                  ),
                ],
                if (item.assignedCount > 0) ...[
                  const Text(' • ', style: TextStyle(color: AppTheme.textMuted)),
                  Text(
                    '${item.assignedCount} issued to staff',
                    style: const TextStyle(fontSize: 12, color: AppTheme.info, fontWeight: FontWeight.bold),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),

            // Quick Actions Bar: Restock (+), Issue to Staff (Assign), Return
            Row(
              children: [
                // Restock Action
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.success,
                      side: const BorderSide(color: AppTheme.success, width: 1.2),
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: const Text(
                      'Restock',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                    onPressed: () => showInventoryActionSheet(
                      context: context,
                      item: item,
                      actionType: InventoryActionType.restock,
                    ),
                  ),
                ),
                const SizedBox(width: 8),

                // Issue to Staff Action
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    icon: const Icon(Icons.assignment_ind_outlined, size: 16),
                    label: const Text(
                      'Issue Staff',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                    onPressed: item.isOutOfStock
                        ? null
                        : () => showInventoryActionSheet(
                              context: context,
                              item: item,
                              actionType: InventoryActionType.issue,
                            ),
                  ),
                ),

                // Return from Staff Action (Only if items currently assigned)
                if (item.assignedCount > 0) ...[
                  const SizedBox(width: 8),
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => showInventoryActionSheet(
                      context: context,
                      item: item,
                      actionType: InventoryActionType.returnItem,
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: AppTheme.infoBg,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppTheme.info.withValues(alpha: 0.3)),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.assignment_return_outlined, size: 16, color: AppTheme.info),
                          SizedBox(width: 4),
                          Text(
                            'Return',
                            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: AppTheme.info),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
  Widget _buildTransactionCard(BuildContext context, InventoryTransaction tx) {
    final provider = context.read<AdminProvider>();
    final item = provider.getInventoryItemById(tx.itemId) ?? provider.stockItem;
    final unit = item.unit.isNotEmpty ? item.unit : 'Bundles';

    IconData icon;
    Color color;
    Color bg;
    String actionTitle;
    String badgeText;

    switch (tx.type) {
      case InventoryTransactionType.restock:
        icon = Icons.add_circle_rounded;
        color = const Color(0xFF16A34A);
        bg = const Color(0xFFF0FDF4);
        actionTitle = 'Stock Added';
        badgeText = '+${tx.quantity} $unit';
        break;
      case InventoryTransactionType.issue:
        icon = Icons.remove_circle_rounded;
        color = const Color(0xFFDC2626);
        bg = const Color(0xFFFEF2F2);
        actionTitle = tx.employeeName != null && tx.employeeName!.isNotEmpty
            ? 'Sold to ${tx.employeeName}'
            : 'Stock Reduced';
        badgeText = '-${tx.quantity} $unit';
        break;
      case InventoryTransactionType.returnItem:
        icon = Icons.assignment_return_outlined;
        color = AppTheme.info;
        bg = AppTheme.infoBg;
        actionTitle = 'Returned from ${tx.employeeName ?? "Staff"}';
        badgeText = '+${tx.quantity} $unit';
        break;
      case InventoryTransactionType.damaged:
        icon = Icons.error_outline_rounded;
        color = AppTheme.danger;
        bg = AppTheme.dangerBg;
        actionTitle = 'Damaged / Discarded';
        badgeText = '-${tx.quantity} $unit';
        break;
      case InventoryTransactionType.adjustment:
        icon = Icons.tune_rounded;
        color = AppTheme.warning;
        bg = AppTheme.warningBg;
        actionTitle = 'Stock Adjustment';
        badgeText = '${tx.quantity > 0 ? "+" : ""}${tx.quantity} $unit';
        break;
    }

    final dateStr = AppDateUtils.formatDayMonthYear(tx.date);
    final timeStr = AppDateUtils.formatTime12(tx.date);

    // Filter out redundant notes that just duplicate the action
    String? noteDisplay = tx.notes;
    if (noteDisplay != null) {
      final trimmed = noteDisplay.trim();
      if (trimmed.isEmpty ||
          trimmed.toLowerCase() == actionTitle.toLowerCase() ||
          trimmed.toLowerCase() == 'added ${tx.quantity} bundles' ||
          trimmed.toLowerCase() == 'added ${tx.quantity} bundles to stock' ||
          trimmed.toLowerCase() == 'sold to ${tx.employeeName?.toLowerCase()}' ||
          trimmed.toLowerCase() == 'sold / reduced ${tx.quantity} bundles') {
        noteDisplay = null;
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x030F172A),
            blurRadius: 4,
            offset: Offset(0, 1.5),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: color.withValues(alpha: 0.25)),
            ),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  actionTitle,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 1.5),
                Row(
                  children: [
                    const Icon(
                      Icons.access_time_rounded,
                      size: 10.5,
                      color: Color(0xFF94A3B8),
                    ),
                    const SizedBox(width: 3.5),
                    Text(
                      '$dateStr • $timeStr',
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: Color(0xFF64748B),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                if (noteDisplay != null) ...[
                  const SizedBox(height: 1.5),
                  Text(
                    noteDisplay,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: Color(0xFF64748B),
                      fontStyle: FontStyle.italic,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: color.withValues(alpha: 0.3)),
            ),
            child: Text(
              badgeText,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_rounded, size: 16),
            color: const Color(0xFFDC2626),
            tooltip: 'Print / Share Stock Receipt',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
            onPressed: () async {
              final provider = context.read<AdminProvider>();
              final item = provider.getInventoryItemById(tx.itemId) ?? provider.stockItem;
              final pdfBytes = await PdfExportService.generateStockReceiptPdf(
                transaction: tx,
                item: item,
                companyName: provider.companyName,
                companyAddress: provider.companyAddress,
              );
              if (context.mounted) {
                PdfExportService.showPdfExportSheet(
                  context: context,
                  bytes: pdfBytes,
                  filename: 'Stock_Receipt_${tx.id}.pdf',
                  documentTitle: 'Stock Receipt • ${item.name}',
                  documentSubtitle: 'Tx #${tx.id} • ${tx.type.name.toUpperCase()} ${tx.quantity} ${item.unit}',
                );
              }
            },
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Stock Hub Hero Card & Modal Actions
  // ---------------------------------------------------------------------------

  Widget _buildPrimaryStockHeroCard(BuildContext context, AdminProvider provider) {
    final stock = provider.stockItem;
    final isOut = stock.quantity == 0;
    final isLow = stock.isLowStock;
    final unitLabel = stock.unit.isNotEmpty ? stock.unit : 'Units';

    final Color statusColor = isOut
        ? const Color(0xFFDC2626)
        : (isLow ? const Color(0xFFD97706) : const Color(0xFF16A34A));
    final Color statusBg = isOut
        ? const Color(0xFFFEF2F2)
        : (isLow ? const Color(0xFFFFFBEB) : const Color(0xFFF0FDF4));
    final String statusText = isOut
        ? 'Out of Stock'
        : (isLow ? 'Low Stock Alert' : 'In Stock');

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isLow || isOut
              ? statusColor.withValues(alpha: 0.3)
              : const Color(0xFFE2E8F0),
          width: isLow || isOut ? 1.5 : 1.0,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x060F172A),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppTheme.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                  border:
                      Border.all(color: AppTheme.primary.withValues(alpha: 0.2)),
                ),
                child: const Icon(
                  Icons.inventory_2_rounded,
                  color: AppTheme.primary,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      stock.name.isNotEmpty ? stock.name : 'Stock',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.3,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Primary Stock Unit • $unitLabel',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: statusColor.withValues(alpha: 0.3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: statusColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      statusText,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: statusColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Big Stock Counter Display
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFF1F5F9)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'AVAILABLE QUANTITY',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Flexible(
                            child: Text(
                              '${stock.quantity}',
                              style: TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -1,
                                color: statusColor,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            unitLabel,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF475569),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text(
                        'Min Alert',
                        style: TextStyle(
                            fontSize: 10,
                            color: Color(0xFF64748B),
                            fontWeight: FontWeight.w600),
                      ),
                      Text(
                        '${stock.minStockAlert} $unitLabel',
                        style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF0F172A),
                            fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Primary Action Buttons: Add Stock & Reduce Stock
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF16A34A),
                    foregroundColor: Colors.white,
                    elevation: 1,
                    shadowColor:
                        const Color(0xFF16A34A).withValues(alpha: 0.3),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.add_circle_rounded, size: 19),
                  label: const Text(
                    'ADD STOCK',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                    ),
                  ),
                  onPressed: () =>
                      _showAddStockDialog(context, provider, stock),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFDC2626),
                    foregroundColor: Colors.white,
                    elevation: 1,
                    shadowColor:
                        const Color(0xFFDC2626).withValues(alpha: 0.3),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.remove_circle_rounded, size: 19),
                  label: const Text(
                    'REDUCE STOCK',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                    ),
                  ),
                  onPressed: () =>
                      _showReduceStockDialog(context, provider, stock),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Quick 1-Tap Adjustment Steppers (Scrollable to prevent any screen overflow)
          Row(
            children: [
              const Text(
                'Quick:',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: [
                      _buildQuickStepChip(
                        label: '+5',
                        color: const Color(0xFF16A34A),
                        bgColor: const Color(0xFFF0FDF4),
                        onTap: () => _quickAdjust(context, provider, 5),
                      ),
                      const SizedBox(width: 5),
                      _buildQuickStepChip(
                        label: '+10',
                        color: const Color(0xFF16A34A),
                        bgColor: const Color(0xFFF0FDF4),
                        onTap: () => _quickAdjust(context, provider, 10),
                      ),
                      const SizedBox(width: 5),
                      _buildQuickStepChip(
                        label: '+50',
                        color: const Color(0xFF16A34A),
                        bgColor: const Color(0xFFF0FDF4),
                        onTap: () => _quickAdjust(context, provider, 50),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        width: 1,
                        height: 16,
                        color: const Color(0xFFE2E8F0),
                      ),
                      const SizedBox(width: 8),
                      _buildQuickStepChip(
                        label: '-1',
                        color: const Color(0xFFDC2626),
                        bgColor: const Color(0xFFFEF2F2),
                        onTap: () => _quickAdjust(context, provider, -1),
                      ),
                      const SizedBox(width: 5),
                      _buildQuickStepChip(
                        label: '-5',
                        color: const Color(0xFFDC2626),
                        bgColor: const Color(0xFFFEF2F2),
                        onTap: () => _quickAdjust(context, provider, -5),
                      ),
                      const SizedBox(width: 5),
                      _buildQuickStepChip(
                        label: '-10',
                        color: const Color(0xFFDC2626),
                        bgColor: const Color(0xFFFEF2F2),
                        onTap: () => _quickAdjust(context, provider, -10),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickStepChip({
    required String label,
    required Color color,
    required Color bgColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
      ),
    );
  }

  Future<void> _quickAdjust(
      BuildContext context, AdminProvider provider, int delta) async {
    final stock = provider.stockItem;
    final unit = stock.unit.isNotEmpty ? stock.unit : 'Units';
    if (delta < 0 && stock.quantity + delta < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Cannot reduce ${delta.abs()} $unit. Only ${stock.quantity} available in stock.'),
          backgroundColor: const Color(0xFFDC2626),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    await provider.adjustStock(delta);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(delta > 0
              ? 'Added +$delta $unit. New stock: ${stock.quantity + delta} $unit.'
              : 'Reduced ${delta.abs()} $unit. New stock: ${stock.quantity + delta} $unit.'),
          backgroundColor:
              delta > 0 ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _showAddStockDialog(
    BuildContext context,
    AdminProvider provider,
    InventoryItem item,
  ) {
    final qtyCtrl = TextEditingController(text: '10');
    final notesCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            final bottomInset = MediaQuery.of(sheetCtx).viewInsets.bottom;
            return Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0FDF4),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.add_circle_rounded,
                            color: Color(0xFF16A34A), size: 24),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Add Stock',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            Text(
                              'Current Stock: ${item.quantity} ${item.unit.isNotEmpty ? item.unit : "Units"}',
                              style: const TextStyle(
                                  fontSize: 12, color: Color(0xFF64748B)),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, size: 20),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Quick Presets:',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF475569)),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: [5, 10, 25, 50, 100].map((count) {
                      return ActionChip(
                        label: Text('+$count'),
                        backgroundColor: const Color(0xFFF0FDF4),
                        labelStyle: const TextStyle(
                          color: Color(0xFF16A34A),
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                        side: const BorderSide(color: Color(0xFFBBF7D0)),
                        onPressed: () {
                          setSheetState(() {
                            qtyCtrl.text = count.toString();
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Quantity to Add (${item.unit.isNotEmpty ? item.unit : "Units"}) *',
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B)),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: qtyCtrl,
                    keyboardType: TextInputType.number,
                    autofocus: true,
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A)),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      hintText: 'Enter quantity',
                      prefixIcon: const Icon(Icons.inventory_rounded,
                          color: Color(0xFF16A34A), size: 20),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                            color: Color(0xFF16A34A), width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Reason / Supplier Note (Optional)',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B)),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: notesCtrl,
                    style:
                        const TextStyle(fontSize: 13, color: Color(0xFF0F172A)),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      hintText: 'e.g. Factory delivery, morning batch',
                      hintStyle: const TextStyle(
                          fontSize: 12, color: Color(0xFF94A3B8)),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF16A34A),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.add_circle_rounded, size: 20),
                      label: const Text(
                        'CONFIRM ADD STOCK',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.3),
                      ),
                      onPressed: () async {
                        final addQty = int.tryParse(qtyCtrl.text.trim()) ?? 0;
                        if (addQty <= 0) return;
                        final unit = item.unit.isNotEmpty ? item.unit : 'Units';
                        await provider.adjustStock(
                          addQty,
                          notes: notesCtrl.text.trim().isNotEmpty
                              ? notesCtrl.text.trim()
                              : 'Added $addQty $unit',
                        );
                        if (context.mounted) {
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                  'Successfully added $addQty $unit to stock.'),
                              backgroundColor: const Color(0xFF16A34A),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        }
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showReduceStockDialog(
    BuildContext context,
    AdminProvider provider,
    InventoryItem item,
  ) {
    final qtyCtrl = TextEditingController(text: '1');
    final customerCtrl = TextEditingController();
    String? localError;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            final bottomInset = MediaQuery.of(sheetCtx).viewInsets.bottom;
            return Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.remove_circle_rounded,
                            color: Color(0xFFDC2626), size: 24),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Reduce Stock',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            Text(
                              'Current Stock: ${item.quantity} ${item.unit.isNotEmpty ? item.unit : "Units"}',
                              style: const TextStyle(
                                  fontSize: 12, color: Color(0xFF64748B)),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, size: 20),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  if (localError != null) ...[
                    const SizedBox(height: 10),
                    Text(localError!,
                        style: const TextStyle(
                            color: Color(0xFFDC2626),
                            fontSize: 12,
                            fontWeight: FontWeight.w700)),
                  ],
                  const SizedBox(height: 16),
                  const Text(
                    'Quick Presets:',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF475569)),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: [1, 2, 5, 10, 20].map((count) {
                      return ActionChip(
                        label: Text('-$count'),
                        backgroundColor: const Color(0xFFFEF2F2),
                        labelStyle: const TextStyle(
                          color: Color(0xFFDC2626),
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                        side: const BorderSide(color: Color(0xFFFECACA)),
                        onPressed: () {
                          setSheetState(() {
                            qtyCtrl.text = count.toString();
                            localError = null;
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Quantity to Reduce (${item.unit.isNotEmpty ? item.unit : "Units"}) *',
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B)),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: qtyCtrl,
                    keyboardType: TextInputType.number,
                    autofocus: true,
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A)),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      hintText: 'Enter quantity',
                      prefixIcon: const Icon(Icons.outbox_rounded,
                          color: Color(0xFFDC2626), size: 20),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                            color: Color(0xFFDC2626), width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Customer Name *',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B)),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: customerCtrl,
                    style:
                        const TextStyle(fontSize: 13, color: Color(0xFF0F172A)),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      hintText: 'Enter customer name',
                      prefixIcon: const Icon(Icons.person_outline_rounded,
                          color: Color(0xFFDC2626), size: 20),
                      hintStyle: const TextStyle(
                          fontSize: 12, color: Color(0xFF94A3B8)),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                            color: Color(0xFFDC2626), width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFDC2626),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.remove_circle_rounded, size: 20),
                      label: const Text(
                        'CONFIRM REDUCE STOCK',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.3),
                      ),
                      onPressed: () async {
                        final reduceQty =
                            int.tryParse(qtyCtrl.text.trim()) ?? 0;
                        if (reduceQty <= 0) return;
                        if (reduceQty > item.quantity) {
                          final unit = item.unit.isNotEmpty ? item.unit : 'Units';
                          setSheetState(() {
                            localError =
                                'Cannot reduce $reduceQty $unit. Only ${item.quantity} available in stock.';
                          });
                          return;
                        }
                        final custName = customerCtrl.text.trim();
                        final unit = item.unit.isNotEmpty ? item.unit : 'Units';
                        await provider.adjustStock(
                          -reduceQty,
                          customerName: custName.isNotEmpty ? custName : null,
                        );
                        if (context.mounted) {
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(custName.isNotEmpty
                                  ? 'Successfully sold $reduceQty $unit to $custName.'
                                  : 'Successfully reduced $reduceQty $unit from stock.'),
                              backgroundColor: const Color(0xFFDC2626),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        }
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
