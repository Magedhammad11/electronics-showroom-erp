import 'package:almas/models/app_notification.dart';
import 'package:almas/models/app_settings.dart';
import 'package:almas/models/audit_log.dart';
import 'package:almas/models/category.dart';
import 'package:almas/models/dashboard.dart';
import 'package:almas/models/inventory_transaction.dart';
import 'package:almas/models/invoice.dart';
import 'package:almas/models/order.dart';
import 'package:almas/models/product.dart';
import 'package:almas/models/realtime_event.dart';
import 'package:almas/models/reports.dart';
import 'package:almas/models/role.dart';
import 'package:almas/models/user.dart';
import 'package:almas/network/api_exception.dart';
import 'package:almas/network/api_response.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';

void main() {
  group('User', () {
    test('parses role and permissions', () {
      final u = User.fromJson(userJson());
      expect(u.id, 3);
      expect(u.roleName, 'technician');
      expect(u.role!.label, 'Technician');
      expect(u.can('orders.create'), isTrue);
      expect(u.can('orders.approve'), isFalse);
      expect(u.isActive, isTrue);
      expect(u.createdAt, DateTime.utc(2026, 11, 19, 10, 15));
    });

    test('tolerates missing role / null fields', () {
      final u = User.fromJson({'id': '7', 'name': null, 'permissions': null});
      expect(u.id, 7);
      expect(u.name, '');
      expect(u.role, isNull);
      expect(u.permissions, isEmpty);
    });

    test('UserInput omits empty password', () {
      const input = UserInput(name: 'a', email: 'b', phone: 'c', roleId: 3, status: 'active');
      expect(input.toJson().containsKey('password'), isFalse);
      expect(input.toJson()['role_id'], 3);
    });
  });

  test('Role and permissions accept strings or objects', () {
    final r = Role.fromJson({
      'id': 1,
      'name': 'manager',
      'label': 'Manager',
      'permissions': ['orders.approve', {'name': 'pos.sell'}],
    });
    expect(r.permissions, ['orders.approve', 'pos.sell']);
    expect(PermissionItem.fromAny('orders.approve').group, 'orders');
    expect(PermissionItem.fromAny({'name': 'pos.sell', 'label': 'Sell'}).label, 'Sell');
  });

  test('Category', () {
    final c = Category.fromJson({
      'id': 1,
      'name': 'ثلاجات',
      'image_url': 'https://x/y.jpg',
      'status': 'active',
      'products_count': 12,
    });
    expect(c.productsCount, 12);
    expect(c.isActive, isTrue);
  });

  group('Product', () {
    test('parses numbers given as int/double', () {
      final p = Product.fromJson(productJson());
      expect(p.sellingPrice, 25000.0);
      expect(p.purchasePrice, 21000.0);
      expect(p.category!.name, 'ثلاجات');
      expect(p.availableQuantity, 7);
      expect(p.reservedQuantity, 2);
      expect(p.soldQuantity, 15);
      expect(p.qrCode, 'ALMAS-P-FR-018');
    });

    test('manager-only fields may be absent', () {
      final json = productJson()
        ..remove('purchase_price')
        ..remove('reserved_quantity')
        ..remove('sold_quantity');
      final p = Product.fromJson(json);
      expect(p.purchasePrice, isNull);
      expect(p.reservedQuantity, isNull);
    });

    test('ProductInput sends initial_quantity only when set', () {
      const input = ProductInput(
        categoryId: 1,
        name: 'n',
        code: 'c',
        sku: 's',
        purchasePrice: 1,
        sellingPrice: 2,
        minimumStock: 3,
        status: 'active',
        initialQuantity: 5,
      );
      expect(input.toJson()['initial_quantity'], 5);
      expect(input.toJson()['barcode'], isNull);
    });
  });

  group('Order', () {
    test('parses detail with items, history and allowed_actions', () {
      final o = Order.fromJson(orderJson());
      expect(o.orderNumber, 'ORD-20261119-000055');
      expect(o.status, 'pending_approval');
      expect(o.longitude, 31.0);
      expect(o.hasLocation, isTrue);
      expect(o.items.single.totalPrice, 25000.0);
      expect(o.history.single.toStatus, 'pending_approval');
      expect(o.history.single.fromStatus, isNull);
      expect(o.allowedActions, ['approve', 'reject', 'cancel']);
      expect(o.can('approve'), isTrue);
      expect(o.can('prepare'), isFalse);
      expect(o.technician!.phone, '0100');
    });

    test('list item without items/history', () {
      final json = orderJson()
        ..remove('items')
        ..remove('history');
      final o = Order.fromJson(json);
      expect(o.items, isEmpty);
      expect(o.itemsCount, 2);
    });

    test('CreateOrderInput body', () {
      const input = CreateOrderInput(
        customerName: 'a',
        customerPhone: 'b',
        governorate: 'c',
        city: 'd',
        area: 'e',
        address: 'f',
        items: [OrderLineInput(productId: 10, quantity: 2)],
      );
      final body = input.toJson();
      expect(body['items'], [
        {'product_id': 10, 'quantity': 2},
      ]);
      expect(body.containsKey('latitude'), isFalse);
    });
  });

  test('Invoice', () {
    final i = Invoice.fromJson(invoiceJson());
    expect(i.total, 1100.0);
    expect(i.discount, 100.0);
    expect(i.items.single.quantity, 2);
    expect(i.store!.name, 'ALMAS - الماس');
    expect(i.createdBy!.name, 'Cashier');
    expect(i.isCancelled, isFalse);
  });

  test('PosCheckoutInput omits zero discount', () {
    const input = PosCheckoutInput(
      items: [
        {'product_id': 1, 'quantity': 1},
      ],
      paymentMethod: 'instapay',
      discount: 0,
    );
    expect(input.toJson().containsKey('discount'), isFalse);
    expect(input.toJson()['payment_method'], 'instapay');
  });

  test('InventoryTransaction', () {
    final t = InventoryTransaction.fromJson({
      'id': 1,
      'product': {'id': 10, 'name': 'P', 'code': 'C'},
      'user': {'id': 2, 'name': 'U'},
      'order_id': 55,
      'order_number': 'ORD-1',
      'invoice_id': null,
      'invoice_number': null,
      'type': 'reserve',
      'quantity': 1,
      'available_before': 8,
      'available_after': 7,
      'reserved_before': 1,
      'reserved_after': 2,
      'sold_before': 15,
      'sold_after': 15,
      'notes': null,
      'created_at': '2026-11-19T10:15:00.000000Z',
    });
    expect(t.type, 'reserve');
    expect(t.product!.code, 'C');
    expect(t.availableAfter, 7);
    expect(t.reservedAfter, 2);
  });

  test('AppNotification', () {
    final n = AppNotification.fromJson({
      'id': 1,
      'title': 'طلب جديد',
      'body': 'body',
      'type': 'order.created',
      'related_id': 55,
      'read_at': null,
      'created_at': '2026-11-19T10:15:00.000000Z',
    });
    expect(n.isRead, isFalse);
    expect(n.isOrderRelated, isTrue);
    expect(n.markedRead().isRead, isTrue);
  });

  test('ManagerDashboard groups statuses', () {
    final d = ManagerDashboard.fromJson({
      'products_count': 120,
      'total_available': 950,
      'total_reserved': 14,
      'total_sold': 430,
      'sales_total': 1250000.00,
      'sales_today': 32000,
      'invoices_today': 5,
      'orders_total': 210,
      'orders_by_status': {
        'pending_approval': 3,
        'approved': 1,
        'preparing': 2,
        'ready_for_pickup': 1,
        'assigned': 1,
        'received': 0,
        'out_for_delivery': 2,
        'arrived': 0,
        'delivered': 190,
        'rejected': 4,
        'cancelled': 6,
      },
      'low_stock_count': 4,
      'low_stock_products': [productJson()],
      'recent_orders': [orderJson()],
    });
    expect(d.newOrders, 3);
    expect(d.preparingOrders, 4);
    expect(d.inDeliveryOrders, 3);
    expect(d.count('delivered'), 190);
    expect(d.salesToday, 32000.0);
    expect(d.lowStockProducts.single.code, 'FR-018');
    expect(d.recentOrders.single.id, 55);
  });

  test('RoleDashboard (delivery)', () {
    final d = RoleDashboard.fromJson({
      'orders_total': 4,
      'orders_by_status': {'assigned': 2, 'delivered': 2},
      'recent_orders': [],
      'delivered_today': 1,
    });
    expect(d.deliveredToday, 1);
    expect(d.count('assigned'), 2);
  });

  test('Reports', () {
    final s = ReportSummary.fromJson({'sales_total': 10, 'cash_total': 6, 'instapay_total': 4, 'invoices_count': 2});
    expect(s.instapayTotal, 4.0);
    final p = SalesPoint.fromJson({'period': '2026-11-19', 'invoices_count': 2, 'total': 10.5});
    expect(p.total, 10.5);
    final b = BestSellingItem.fromJson({'product_id': 1, 'product_name': 'P', 'product_code': 'C', 'quantity': 3, 'revenue': 9});
    expect(b.revenue, 9.0);
    final m = InventoryMovementItem.fromJson({'type': 'sale', 'transactions_count': 2, 'total_quantity': 5});
    expect(m.totalQuantity, 5);
    final t = TechnicianPerformance.fromJson({'user_id': 3, 'name': 'T', 'orders_total': 5, 'delivered_value': 100});
    expect(t.deliveredValue, 100.0);
    final dp = DeliveryPerformance.fromJson({'user_id': 4, 'name': 'D', 'avg_delivery_minutes': null});
    expect(dp.avgDeliveryMinutes, isNull);
  });

  test('AppSettings accepts 0/1 booleans', () {
    final s = AppSettings.fromJson({'store_name': 'ALMAS', 'delivery_proof_required': 1, 'low_stock_alerts': '0'});
    expect(s.deliveryProofRequired, isTrue);
    expect(s.lowStockAlerts, isFalse);
  });

  test('AuditLog tolerant parsing', () {
    final a = AuditLog.fromJson({
      'id': 1,
      'action': 'invoice.printed',
      'user': {'id': 2, 'name': 'U'},
      'entity_type': r'App\Models\Invoice',
      'entity_id': 9,
      'new_values': {'print_count': 1},
    });
    expect(a.entityLabel, 'Invoice #9');
    expect(a.newValues['print_count'], 1);
  });

  test('Realtime event payloads', () {
    const e = RealtimeEvent(
      channel: 'private-managers',
      event: 'order.updated',
      data: {
        'order': {'id': 55, 'order_number': 'ORD', 'status': 'approved', 'technician_id': 3, 'delivery_id': null},
      },
    );
    expect(e.isOrderEvent, isTrue);
    expect(e.order!.status, 'approved');
    const inv = RealtimeEvent(
      channel: 'private-managers',
      event: 'inventory.updated',
      data: {'product_id': 10, 'available_quantity': 6, 'reserved_quantity': 3, 'sold_quantity': 15},
    );
    expect(inv.inventory!.availableQuantity, 6);
  });

  group('Envelope', () {
    test('paginated success', () {
      final res = ApiResponse.fromJson({
        'success': true,
        'message': 'OK',
        'data': [productJson(), productJson()],
        'meta': {'current_page': 1, 'last_page': 4, 'per_page': 20, 'total': 73},
      });
      final page = res.paginated(Product.fromJson);
      expect(page.items, hasLength(2));
      expect(page.meta.total, 73);
      expect(page.hasMore, isTrue);
      expect(page.meta.nextPage, 2);
    });

    test('error envelope → ApiException', () {
      final e = ApiException.fromResponse(409, {
        'success': false,
        'message': 'الكمية المتاحة غير كافية',
        'code': 'INSUFFICIENT_STOCK',
        'errors': {
          'items.0.quantity': ['المتاح 2 فقط'],
        },
      });
      expect(e.code, ApiErrorCode.insufficientStock);
      expect(e.isInsufficientStock, isTrue);
      expect(e.statusCode, 409);
      expect(e.fieldError('items.0.quantity'), 'المتاح 2 فقط');
      expect(e.allErrorMessages, ['المتاح 2 فقط']);
    });
  });
}
