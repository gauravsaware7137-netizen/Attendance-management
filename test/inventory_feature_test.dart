import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:attendance_admin/models/employee.dart';
import 'package:attendance_admin/models/inventory_item.dart';
import 'package:attendance_admin/providers/admin_provider.dart';
import 'package:attendance_admin/screens/inventory_screen.dart';
import 'package:attendance_admin/services/firebase_attendance_service.dart';
import 'package:attendance_admin/theme/app_theme.dart';

void main() {
  group('Inventory Management Unit & Provider Tests', () {
    test('Create item, restock, issue to employee, and return item', () async {
      final service = FirebaseAttendanceService();
      final provider = AdminProvider(service);

      final employee = Employee(
        id: 'emp-inv-1',
        name: 'Rahul Sharma',
        employeeId: 'EMP-9001',
        phone: '9876543210',
        email: 'rahul@example.com',
        shift: '09:00 AM - 05:30 PM',
        avatarInitials: 'RS',
        department: 'Operations',
        createdAt: DateTime.now(),
      );
      await provider.enrollEmployee(employee);

      // 1. Add new Inventory Item
      final item = InventoryItem(
        id: 'item-101',
        name: 'Safety Helmet Pro',
        itemCode: 'SH-001',
        category: 'Uniforms & Safety',
        quantity: 10,
        unit: 'Pcs',
        minStockAlert: 3,
        unitPrice: 450.0,
        location: 'Aisle 3',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final saved = await provider.addInventoryItem(item);
      expect(saved.id, equals('item-101'));
      expect(provider.totalInventoryItemsCount, equals(1));
      expect(provider.inventoryItems.first.quantity, equals(10));
      expect(provider.totalInventoryStockValue, equals(4500.0));
      expect(provider.lowStockItemsCount, equals(0));

      // 2. Restock Item (+5 Pcs)
      await provider.restockInventoryItem(
        itemId: 'item-101',
        quantity: 5,
        notes: 'Monthly batch delivery',
      );
      expect(provider.getInventoryItemById('item-101')?.quantity, equals(15));
      expect(provider.totalInventoryStockValue, equals(6750.0));

      // 3. Issue to Employee (Issue 4 helmets)
      await provider.issueInventoryItem(
        itemId: 'item-101',
        employeeId: employee.id,
        employeeName: employee.name,
        quantity: 4,
        notes: 'Site inspection gear',
      );

      final issuedItem = provider.getInventoryItemById('item-101');
      expect(issuedItem?.quantity, equals(11));
      expect(issuedItem?.assignedCount, equals(4));
      expect(provider.totalAssignedItemsCount, equals(4));

      // 4. Return from Employee (Return 2 helmets)
      await provider.returnInventoryItem(
        itemId: 'item-101',
        employeeId: employee.id,
        employeeName: employee.name,
        quantity: 2,
        notes: 'Returned after site completion',
      );

      final returnedItem = provider.getInventoryItemById('item-101');
      expect(returnedItem?.quantity, equals(13));
      expect(returnedItem?.assignedCount, equals(2));
      expect(provider.totalAssignedItemsCount, equals(2));

      // 5. Test Low Stock calculation
      await provider.issueInventoryItem(
        itemId: 'item-101',
        employeeId: employee.id,
        employeeName: employee.name,
        quantity: 11,
      );
      final lowStockItem = provider.getInventoryItemById('item-101');
      expect(lowStockItem?.quantity, equals(2));
      expect(lowStockItem?.isLowStock, isTrue);
      expect(provider.lowStockItemsCount, equals(1));

      // 6. Test Filtering by Category and Search
      provider.setInventoryCategoryFilter('Uniforms & Safety');
      expect(provider.filteredInventoryItems.length, equals(1));

      provider.setInventoryCategoryFilter('IT & Electronics');
      expect(provider.filteredInventoryItems.length, equals(0));

      provider.setInventoryCategoryFilter('All');
      provider.setInventorySearchQuery('SH-001');
      expect(provider.filteredInventoryItems.length, equals(1));

      provider.setInventorySearchQuery('NonExistent');
      expect(provider.filteredInventoryItems.length, equals(0));
    });

    test('Adjust Kurkure stock with customer name logs transaction properly', () async {
      final service = FirebaseAttendanceService();
      final provider = AdminProvider(service);

      // Add 50 bundles of stock
      await provider.adjustKurkureStock(50);
      expect(provider.kurkureItem.quantity, equals(50));

      // Reduce 10 bundles sold to Ramesh Kirana
      await provider.adjustKurkureStock(-10, customerName: 'Ramesh Kirana Store');
      expect(provider.kurkureItem.quantity, equals(40));

      // Check transaction logs
      final tx = provider.inventoryTransactions.firstWhere(
        (t) => t.type == InventoryTransactionType.issue,
      );
      expect(tx.employeeName, equals('Ramesh Kirana Store'));
      expect(tx.quantity, equals(10));
    });
  });

  group('Inventory Screen Widget Tests', () {
    testWidgets('Renders InventoryScreen tabs, KPI stats, and item cards', (tester) async {
      final service = FirebaseAttendanceService();
      final provider = AdminProvider(service);

      final item = InventoryItem(
        id: 'item-w-1',
        name: 'Dell Precision Laptop',
        itemCode: 'LAP-501',
        category: 'IT & Electronics',
        quantity: 8,
        unit: 'Units',
        minStockAlert: 2,
        unitPrice: 65000.0,
        location: 'Tech Lab Shelf B',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      await provider.addInventoryItem(item);

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: provider,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const InventoryScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Check App Bar Title
      expect(find.text('Stock Management'), findsOneWidget);

      // Check item in list
      expect(find.text('Dell Precision Laptop'), findsOneWidget);
      expect(find.text('LAP-501'), findsOneWidget);
      expect(find.text('IT & Electronics'), findsAtLeastNWidgets(1));
    });

    testWidgets('Renders zero-state on compact screens without overflow', (tester) async {
      tester.view.physicalSize = const Size(360, 640) * 2.0;
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final service = FirebaseAttendanceService();
      final provider = AdminProvider(service);

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: provider,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const InventoryScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Stock Management'), findsOneWidget);
      expect(find.text('Stock'), findsOneWidget);
    });

    testWidgets('Renders stock history under Stock card with add and reduce entries', (tester) async {
      final service = FirebaseAttendanceService();
      final provider = AdminProvider(service);

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: provider,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const InventoryScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Initially zero state card in history section
      expect(find.text('STOCK HISTORY (ADD / REDUCE)'), findsOneWidget);
      expect(find.text('No Stock History Yet'), findsOneWidget);

      // Add 25 bundles
      await provider.adjustKurkureStock(25, notes: 'Morning fresh batch');
      await tester.pumpAndSettle();

      expect(find.text('Stock Added'), findsOneWidget);
      expect(find.text('+25 Bundles'), findsOneWidget);
      expect(find.text('Morning fresh batch'), findsOneWidget);

      // Reduce 5 bundles sold to Ramesh Kirana
      await provider.adjustKurkureStock(-5, customerName: 'Ramesh Kirana');
      await tester.pumpAndSettle();

      expect(find.text('Sold to Ramesh Kirana'), findsOneWidget);
      expect(find.text('-5 Bundles'), findsOneWidget);
    });

    test('Generate stock report CSV for month, 6-month, and year', () async {
      final service = FirebaseAttendanceService();
      final provider = AdminProvider(service);

      await provider.adjustStock(50, notes: 'Initial supplier delivery');
      await provider.adjustStock(-15, customerName: 'Ramesh Kirana');

      // Month
      final monthCsv = provider.generateStockReportCsv(rangeType: 'month');
      expect(monthCsv, contains('STOCK INVENTORY & TRANSACTION REPORT'));
      expect(monthCsv, contains('Stock Added'));
      expect(monthCsv, contains('Sold to Customer'));
      expect(monthCsv, contains('Ramesh Kirana'));

      // 6-Month
      final sixMonthCsv = provider.generateStockReportCsv(rangeType: '6month');
      expect(sixMonthCsv, contains('Last 6 Months'));
      expect(sixMonthCsv, contains('+50'));
      expect(sixMonthCsv, contains('-15'));

      // Year
      final yearCsv = provider.generateStockReportCsv(rangeType: 'year');
      expect(yearCsv, contains('Full Year'));
    });

    testWidgets('Tapping download button opens Download Stock Data bottom sheet with filters', (tester) async {
      final service = FirebaseAttendanceService();
      final provider = AdminProvider(service);
      await provider.adjustStock(30);

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: provider,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const InventoryScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap the download icon in AppBar
      final dlBtn = find.byTooltip('Download stock report');
      expect(dlBtn, findsOneWidget);
      await tester.tap(dlBtn);
      await tester.pumpAndSettle();

      // Verify bottom sheet opened
      expect(find.text('Download Stock Data'), findsOneWidget);
      expect(find.text('By Month'), findsOneWidget);
      expect(find.text('6 Months'), findsOneWidget);
      expect(find.text('By Year'), findsOneWidget);
      expect(find.text('DOWNLOAD CSV FILE'), findsOneWidget);
      expect(find.text('Copy CSV'), findsOneWidget);

      // Tap '6 Months'
      await tester.tap(find.text('6 Months'));
      await tester.pumpAndSettle();

      // Tap 'By Year'
      await tester.tap(find.text('By Year'));
      await tester.pumpAndSettle();
    });
  });
}
