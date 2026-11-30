import 'package:flutter/material.dart';
import '../models/inventory_item.dart';
import '../screens/add_stock_item_screen.dart';

/// Opens the dedicated full-screen Add / Edit Stock Item page.
void showAddEditInventoryItemSheet(
  BuildContext context, {
  InventoryItem? itemToEdit,
}) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (ctx) => AddStockItemScreen(itemToEdit: itemToEdit),
    ),
  );
}
