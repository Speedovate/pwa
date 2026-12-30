import 'package:pwa/utils/map_types.dart' as gmaps;

/// A booked tour during the trip: `taxi_order.tour_order` from `GET /taxi/current/order`
/// (null for every booking that isn't a tour). Hours and price were copied at booking;
/// the clock starts at pickup. The driver marks each stop arrived, then done.
class TourTrip {
  TourTrip({
    this.includedHours = 0,
    this.extendedHours = 0,
    this.total = 0,
    this.startedAt,
    this.endsAt,
    this.stops = const [],
    this.dropoffLegKm,
    this.dropoffLegMinutes,
  });

  final double includedHours;
  final double extendedHours;
  final double total;

  /// Set by the server at pickup ("enroute").
  final DateTime? startedAt;
  final DateTime? endsAt;
  final List<TourTripStop> stops;

  /// The ride from the last spot to the drop-off (null on tours booked before drop-off existed).
  final double? dropoffLegKm;
  final int? dropoffLegMinutes;

  double get packageHours => includedHours + extendedHours;

  /// The stop the customer is at or heading to; null when every stop is done.
  TourTripStop? get currentStop {
    for (final stop in stops) {
      if (!stop.isDone) return stop;
    }
    return null;
  }

  /// Where the driver is taking the customer now: the current stop, or [dropoff] after the
  /// last one. Null when the server sent no position for the stop.
  gmaps.LatLng? headingTo(gmaps.LatLng dropoff) {
    final current = currentStop;
    return current == null ? dropoff : current.latLng;
  }

  int get doneCount => stops.where((stop) => stop.isDone).length;

  static TourTrip? fromJson(dynamic json) {
    if (json is! Map) return null;
    return TourTrip(
      includedHours: double.tryParse('${json['included_hours']}') ?? 0,
      extendedHours: double.tryParse('${json['extended_hours']}') ?? 0,
      total: double.tryParse('${json['total']}') ?? 0,
      startedAt: _date(json['started_at']),
      endsAt: _date(json['ends_at']),
      stops: [
        for (final row in (json['stops'] is List ? json['stops'] as List : const []))
          if (row is Map) TourTripStop.fromJson(row),
      ]..sort((a, b) => a.sequence.compareTo(b.sequence)),
      dropoffLegKm: double.tryParse('${json['dropoff_leg_km']}'),
      dropoffLegMinutes: int.tryParse('${json['dropoff_leg_minutes']}'),
    );
  }

  Map<String, dynamic> toJson() => {
        'included_hours': includedHours,
        'extended_hours': extendedHours,
        'total': total,
        'started_at': startedAt?.toUtc().toIso8601String(),
        'ends_at': endsAt?.toUtc().toIso8601String(),
        'stops': [for (final stop in stops) stop.toJson()],
        'dropoff_leg_km': dropoffLegKm,
        'dropoff_leg_minutes': dropoffLegMinutes,
      };
}

class TourTripStop {
  TourTripStop({
    required this.id,
    required this.sequence,
    required this.name,
    this.latitude,
    this.longitude,
    this.legKm = 0,
    this.legMinutes = 0,
    this.status = 'pending',
    this.arrivedAt,
    this.leftAt,
  });

  final int id;
  final int sequence;
  final String name;
  final double? latitude;
  final double? longitude;
  final double legKm;
  final int legMinutes;

  /// pending → arrived → done.
  final String status;
  final DateTime? arrivedAt;
  final DateTime? leftAt;

  gmaps.LatLng? get latLng {
    final lat = latitude, lng = longitude;
    if (lat == null || lng == null || (lat == 0 && lng == 0)) return null;
    return gmaps.LatLng(lat, lng);
  }

  bool get isArrived => status == 'arrived';
  bool get isDone => status == 'done';

  factory TourTripStop.fromJson(Map json) => TourTripStop(
        id: int.tryParse('${json['id']}') ?? 0,
        sequence: int.tryParse('${json['sequence']}') ?? 0,
        name: json['name']?.toString() ?? '',
        latitude: double.tryParse('${json['latitude']}'),
        longitude: double.tryParse('${json['longitude']}'),
        legKm: double.tryParse('${json['leg_km']}') ?? 0,
        legMinutes: int.tryParse('${json['leg_eta_minutes']}') ?? 0,
        status: json['status']?.toString() ?? 'pending',
        arrivedAt: _date(json['arrived_at']),
        leftAt: _date(json['left_at']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'sequence': sequence,
        'name': name,
        'latitude': latitude,
        'longitude': longitude,
        'leg_km': legKm,
        'leg_eta_minutes': legMinutes,
        'status': status,
        'arrived_at': arrivedAt?.toUtc().toIso8601String(),
        'left_at': leftAt?.toUtc().toIso8601String(),
      };
}

/// The trip status bar text for a tour that has started: "At Ugong Rock",
/// "Going to Ugong Rock", or "Going to Drop-off" after the last stop.
String tourTripStatus(TourTrip trip) {
  final current = trip.currentStop;
  if (current == null) return 'Going to Drop-off';
  return current.isArrived ? 'At ${current.name}' : 'Going to ${current.name}';
}

/// Minutes as a clock: 192 → "3:12", 45 → "0:45".
String tourClock(int minutes) => '${minutes ~/ 60}:${(minutes % 60).toString().padLeft(2, '0')}';

DateTime? _date(dynamic value) => value == null ? null : DateTime.tryParse('$value')?.toLocal();
