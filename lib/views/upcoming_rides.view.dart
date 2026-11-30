import 'package:flutter/material.dart';
import 'package:pwa/models/order.model.dart';
import 'package:pwa/requests/order.request.dart';

class UpcomingRidesView extends StatefulWidget {
  const UpcomingRidesView({super.key});

  @override
  State<UpcomingRidesView> createState() => _UpcomingRidesViewState();
}

class _UpcomingRidesViewState extends State<UpcomingRidesView> {
  final _request = OrderRequest();
  final List<Order> _rides = [];
  int _nextPage = 1;
  bool _hasMore = true;
  bool _loading = false;
  bool _showError = false;

  @override
  void initState() {
    super.initState();
    _loadRides();
  }

  Future<void> _loadRides({bool refresh = false}) async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _showError = false;
    });
    try {
      final page = refresh ? 1 : _nextPage;
      final rides = await _request.getOrdersRequest(
        page: page,
        status: "scheduled",
      );
      if (!mounted) return;
      setState(() {
        if (refresh) _rides.clear();
        final existingIds = _rides.map((ride) => ride.id).toSet();
        _rides.addAll(
          rides.where(
            (ride) => ride.status == "scheduled" && existingIds.add(ride.id),
          ),
        );
        _nextPage = page + 1;
        _hasMore = rides.length >= 5;
      });
    } catch (_) {
      if (mounted) setState(() => _showError = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _pickupLabel(BuildContext context, Order ride) {
    final pickup = DateTime.tryParse("${ride.pickupDate} ${ride.pickupTime}Z");
    if (pickup == null) return "Pickup time unavailable";
    final date = MaterialLocalizations.of(context).formatMediumDate(pickup);
    final time = TimeOfDay.fromDateTime(pickup).format(context);
    return "$date · $time Manila time";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF030744),
        title: const Text("Upcoming Rides"),
        actions: [
          IconButton(
            tooltip: "Refresh",
            onPressed: _loading ? null : () => _loadRides(refresh: true),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _loadRides(refresh: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            if (_loading) const LinearProgressIndicator(),
            if (_rides.isEmpty && !_loading && !_showError)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 36),
                child: Center(child: Text("No upcoming rides")),
              ),
            for (final ride in _rides)
              Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: const Icon(Icons.event_available_outlined),
                  title: Text(_pickupLabel(context, ride)),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Pickup · ${ride.taxiOrder?.pickupAddress ?? 'Unavailable'}",
                      ),
                      Text(
                        "Drop-off · ${ride.taxiOrder?.dropoffAddress ?? 'Unavailable'}",
                      ),
                    ],
                  ),
                ),
              ),
            if (_showError)
              Center(
                child: TextButton.icon(
                  onPressed: () => _loadRides(refresh: true),
                  icon: const Icon(Icons.refresh),
                  label: const Text("Couldn't load rides. Try again"),
                ),
              )
            else if (_hasMore && !_loading)
              Center(
                child: TextButton(
                  onPressed: _loadRides,
                  child: const Text("Load more"),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
