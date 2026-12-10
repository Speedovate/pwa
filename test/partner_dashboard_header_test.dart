import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pwa/widgets/partner_dashboard_header.dart';

void main() {
  testWidgets('brand and avatar open the profile on a narrow screen', (
    tester,
  ) async {
    const brand = 'La Paragua Guesthouse and Restaurant';
    const avatar = Key('partner-avatar');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 240,
              child: Builder(
                builder: (context) => PartnerDashboardHeader(
                  brand: brand,
                  accountName: 'Devine Paragua',
                  avatar: const ColoredBox(key: avatar, color: Colors.blue),
                  paymentMode: 'cash',
                  onOpenProfile: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => Scaffold(
                        appBar: AppBar(),
                        body: const Text('Profile'),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final brandStyle = tester.widget<Text>(find.text(brand)).style;
    expect(brandStyle?.fontSize, 18);
    expect(brandStyle?.height, 1.15);
    expect(tester.getSize(find.byType(ClipOval)), const Size(40, 40));
    final pillContent = find.ancestor(
      of: find.text('Cash'),
      matching: find.byWidgetPredicate(
        (widget) => widget is Row && widget.mainAxisSize == MainAxisSize.min,
      ),
    );
    expect(
      find.descendant(
          of: pillContent, matching: find.byIcon(Icons.lock_outline)),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(avatar));
    await tester.pumpAndSettle();
    expect(find.text('Profile'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text(brand));
    await tester.pumpAndSettle();
    expect(find.text('Profile'), findsOneWidget);
  });

  testWidgets('an empty brand falls back to the account name', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PartnerDashboardHeader(
            brand: ' ',
            accountName: 'Devine Paragua',
            avatar: const SizedBox(),
            paymentMode: 'load',
            onOpenProfile: () {},
          ),
        ),
      ),
    );

    expect(find.text('Devine Paragua'), findsOneWidget);
    final pillContent = find.ancestor(
      of: find.text('Load'),
      matching: find.byWidgetPredicate(
        (widget) => widget is Row && widget.mainAxisSize == MainAxisSize.min,
      ),
    );
    expect(
      find.descendant(
          of: pillContent, matching: find.byIcon(Icons.lock_outline)),
      findsOneWidget,
    );
  });
}
