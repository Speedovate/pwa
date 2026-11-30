import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pwa/models/scheduled_ride_quote.model.dart';
import 'package:pwa/widgets/schedule_ride_dialog.widget.dart';

void main() {
  test("Scheduled APIs use locale-independent Manila date and time fields", () {
    expect(
      scheduledPickupParameters(DateTime.utc(2026, 11, 28, 0, 1, 5, 999)),
      {"pickup_date": "2026-11-28", "pickup_time": "00:01:05"},
    );
  });

  test("Only recognized booking rejections show backend messages", () {
    const changedFare =
        "The scheduled fare changed. Review the new estimate and try again.";
    expect(scheduledRideRejectionMessage(400, changedFare), changedFare);
    expect(scheduledRideRejectionMessage(400, "SQLSTATE: database error"), isNull);
    expect(scheduledRideRejectionMessage(503, "SocketException"), isNull);
  });

  testWidgets("Shows actionable estimate errors and retries safely",
      (tester) async {
    var attempts = 0;
    const serviceAreaError =
        "Pickup and drop-off must be in the same service area.";
    await tester.pumpWidget(MaterialApp(
      home: ScheduleRideDialog(loadQuote: (_) {
        attempts++;
        if (attempts == 1) {
          throw const ScheduledRideQuoteException(serviceAreaError);
        }
        return Future.error(StateError("SocketException with internal details"));
      }),
    ));
    await tester.pumpAndSettle();

    final confirm = find.widgetWithText(FilledButton, "Schedule Ride");
    expect(find.text(serviceAreaError), findsOneWidget);
    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);

    await tester.tap(find.text("Retry"));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(find.text(scheduledFareUnavailableMessage), findsOneWidget);
    expect(find.textContaining("SocketException"), findsNothing);
    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
  });

  testWidgets("Schedule Ride confirms a near-future Manila pickup", (
    tester,
  ) async {
    ScheduledRideSelection? selection;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                selection = await showDialog<ScheduledRideSelection>(
                  context: context,
                  builder: (context) => ScheduleRideDialog(
                    loadQuote: (_) async => (
                      vehicleTypeId: 3,
                      pricingProfileId: 19,
                      subTotal: 85.0,
                      discount: 0.0,
                      total: 85.0,
                      paymentId: 1,
                    ),
                  ),
                );
              },
              child: const Text("Open schedule picker"),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text("Open schedule picker"));
    await tester.pumpAndSettle();
    expect(find.text("Pickup date and time in Manila"), findsOneWidget);
    expect(find.text("Estimated fare ₱85 · Cash"), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, "Schedule Ride"));
    await tester.pumpAndSettle();

    final manilaNow = DateTime.now().toUtc().add(const Duration(hours: 8));
    final pickup = selection?.pickup;
    expect(selection?.quote.pricingProfileId, 19);
    expect(pickup, isNotNull);
    expect(pickup!.isAfter(manilaNow), isTrue);
    expect(pickup.difference(manilaNow), lessThan(const Duration(minutes: 6)));
  });

  testWidgets("Changing the pickup refreshes the estimate before confirmation",
      (tester) async {
    final requests = <DateTime>[];
    final updatedQuote = Completer<ScheduledRideQuote>();

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ScheduleRideDialog(loadQuote: (pickup) {
          requests.add(pickup);
          if (requests.length > 1) return updatedQuote.future;

          return Future.value((
            vehicleTypeId: 3,
            pricingProfileId: 19,
            subTotal: 85.0,
            discount: 0.0,
            total: 85.0,
            paymentId: 1,
          ));
        }),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text("Estimated fare ₱85 · Cash"), findsOneWidget);

    await tester.tap(find.byIcon(Icons.calendar_today_outlined));
    await tester.pumpAndSettle();
    final picker = tester.element(find.byType(DatePickerDialog));
    final labels = MaterialLocalizations.of(picker);
    await tester.tap(find.byTooltip(labels.inputDateModeButtonLabel));
    await tester.pumpAndSettle();

    final tomorrow = requests.first.add(const Duration(days: 1));
    await tester.enterText(
        find.byType(TextFormField), labels.formatCompactDate(tomorrow));
    await tester.tap(find.text(labels.okButtonLabel));
    await tester.pump(const Duration(milliseconds: 400));

    expect(requests, hasLength(2));
    expect(requests.last.day, tomorrow.day);
    expect(find.text("Estimated fare ₱85 · Cash"), findsNothing);
    final confirm = find.widgetWithText(FilledButton, "Schedule Ride");
    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);

    updatedQuote.complete((
      vehicleTypeId: 3,
      pricingProfileId: 25,
      subTotal: 95.0,
      discount: 0.0,
      total: 95.0,
      paymentId: 1,
    ));
    await tester.pumpAndSettle();
    expect(find.text("Estimated fare ₱95 · Cash"), findsOneWidget);
    expect(tester.widget<FilledButton>(confirm).onPressed, isNotNull);
  });
}
