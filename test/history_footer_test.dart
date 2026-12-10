import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pwa/models/order.model.dart';
import 'package:pwa/view_models/home.vm.dart';
import 'package:pwa/widgets/order_list_item.widget.dart';

void main() {
  testWidgets('shows Rebook and a centered single-line history date', (
    tester,
  ) async {
    final home = HomeViewModel();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 240,
              child: OrderListItem(
                hvm: home,
                order: Order(
                  id: 123,
                  status: 'delivered',
                  total: 150,
                  paymentMethodId: 1,
                  createdAt: DateTime(2026, 12, 6, 13, 45),
                ),
                onTap: () {},
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Rebook'), findsOneWidget);
    expect(find.text('Reverse'), findsOneWidget);
    final date = tester.widget<Text>(find.text('Dec 6, 2026 • 1:45 PM'));
    expect(date.maxLines, 1);
    expect(date.softWrap, false);
    expect(date.textAlign, TextAlign.center);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    home.dispose();
  });
}
