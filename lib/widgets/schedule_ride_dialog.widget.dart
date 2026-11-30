import 'package:flutter/material.dart';
import 'package:pwa/models/scheduled_ride_quote.model.dart';

class ScheduleRideDialog extends StatefulWidget {
  const ScheduleRideDialog({
    super.key,
    required this.loadQuote,
  });

  final Future<ScheduledRideQuote> Function(DateTime) loadQuote;

  @override
  State<ScheduleRideDialog> createState() => _ScheduleRideDialogState();
}

typedef _QuoteResult = ({ScheduledRideQuote? quote, String? error});

class _ScheduleRideDialogState extends State<ScheduleRideDialog> {
  // UTC fields hold the Manila wall clock for the date/time pickers and API.
  DateTime get _manilaNow =>
      DateTime.now().toUtc().add(const Duration(hours: 8));

  late DateTime _pickup;
  late Future<_QuoteResult> _quote;
  String? _error;

  @override
  void initState() {
    super.initState();
    final initial = _manilaNow.add(const Duration(minutes: 5));
    _pickup = DateTime.utc(
      initial.year,
      initial.month,
      initial.day,
      initial.hour,
      initial.minute,
    );
    _quote = _loadQuote(_pickup);
  }

  Future<_QuoteResult> _loadQuote(DateTime pickup) async {
    try {
      return (quote: await widget.loadQuote(pickup), error: null);
    } on ScheduledRideQuoteException catch (error) {
      return (quote: null, error: error.message);
    } catch (_) {
      return (quote: null, error: scheduledFareUnavailableMessage);
    }
  }

  Future<void> _pickDate() async {
    final now = _manilaNow;
    final today = DateTime(now.year, now.month, now.day);
    final selected = DateTime(_pickup.year, _pickup.month, _pickup.day);
    final date = await showDatePicker(
      context: context,
      initialDate: selected.isBefore(today) ? today : selected,
      currentDate: today,
      firstDate: today,
      lastDate: DateTime(9999, 12, 31),
    );
    if (date == null || !mounted) return;
    _applyPickup(DateTime.utc(
      date.year,
      date.month,
      date.day,
      _pickup.hour,
      _pickup.minute,
    ));
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_pickup),
    );
    if (time == null || !mounted) return;
    _applyPickup(DateTime.utc(
      _pickup.year,
      _pickup.month,
      _pickup.day,
      time.hour,
      time.minute,
    ));
  }

  void _applyPickup(DateTime pickup) {
    setState(() {
      _pickup = pickup;
      _error = null;
      _quote = _loadQuote(pickup);
    });
  }

  void _confirm(ScheduledRideQuote quote) {
    if (!_pickup.isAfter(_manilaNow)) {
      setState(() => _error = "Choose a pickup time in the future.");
      return;
    }
    Navigator.of(context).pop((pickup: _pickup, quote: quote));
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_QuoteResult>(
      future: _quote,
      builder: (context, snapshot) {
        final isLoading = snapshot.connectionState != ConnectionState.done;
        final result = isLoading ? null : snapshot.data;
        final quote = result?.quote;
        return AlertDialog(
          title: const Text("Schedule Ride"),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text("Pickup date and time in Manila"),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_today_outlined),
                label: Text(
                  MaterialLocalizations.of(context).formatMediumDate(_pickup),
                ),
              ),
              OutlinedButton.icon(
                onPressed: _pickTime,
                icon: const Icon(Icons.schedule),
                label: Text(TimeOfDay.fromDateTime(_pickup).format(context)),
              ),
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              const SizedBox(height: 12),
              if (isLoading)
                const LinearProgressIndicator()
              else if (quote != null)
                Text(
                  "Estimated fare ₱${quote.total.toStringAsFixed(0)} · ${quote.paymentId == 1 ? 'Cash' : 'TODA Load'}",
                )
              else ...[
                Text(result?.error ?? scheduledFareUnavailableMessage),
                TextButton(
                  onPressed: () => _applyPickup(_pickup),
                  child: const Text("Retry"),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text("Back"),
            ),
            FilledButton(
              onPressed: quote == null ? null : () => _confirm(quote),
              child: const Text("Schedule Ride"),
            ),
          ],
        );
      },
    );
  }
}
