import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stock_check_mobile/main.dart';
import 'package:stock_check_mobile/models/stock_models.dart';

void main() {
  testWidgets('แสดงหน้า Login เมื่อยังไม่มี JWT Token และตรวจสอบฟอร์มว่างได้', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const StockCheckApp());
    await tester.pumpAndSettle();

    expect(find.text('Stock Check Mobile'), findsOneWidget);
    expect(find.text('เข้าสู่ระบบ'), findsOneWidget);

    await tester.tap(find.text('เข้าสู่ระบบ'));
    await tester.pump();

    expect(
      find.text('กรุณากรอกชื่อผู้ใช้และรหัสผ่านให้ครบถ้วน'),
      findsOneWidget,
    );
  });

  test('แปลง JSON สินค้าและประวัติการเคลื่อนไหวได้ถูกต้อง', () {
    final product = Product.fromJson({
      'id': 1,
      'sku': 'SKU-001',
      'name': 'กระดาษ A4',
      'category_name': 'วัสดุสำนักงาน',
      'unit': 'รีม',
      'quantity': 3,
      'min_stock': 5,
    });

    expect(product.isLowStock, isTrue);

    final movement = StockMovement.fromJson({
      'id': 10,
      'product_id': 1,
      'sku': 'SKU-001',
      'product_name': 'กระดาษ A4',
      'unit': 'รีม',
      'movement_type': 'IN',
      'quantity': 5,
      'note': 'รับของผ่านแอปมือถือ',
      'performed_by': 'admin',
      'created_at': '2026-12-12T02:00:00.000Z',
    });

    expect(movement.isInbound, isTrue);
  });
}