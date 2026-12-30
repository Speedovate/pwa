import 'package:pwa/models/tour_spot.model.dart';

/// "1 hr 20 min", "45 min", "5 hr" (same wording as the server).
String tourDuration(int minutes) {
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  if (hours == 0) return '$rest min';
  return rest == 0 ? '$hours hr' : '$hours hr $rest min';
}

/// One stop of the itinerary from GET /tour/route, with the leg to reach it.
class TourRouteStop {
  const TourRouteStop({
    required this.sequence,
    required this.spotId,
    required this.name,
    required this.legKm,
    required this.legMinutes,
    required this.hours,
    required this.openOnArrival,
    this.earliestArrival,
  });

  final int sequence;
  final int spotId;
  final String name;
  final double legKm;
  final int legMinutes;

  /// Travel only (stay time is up to the customer).
  final DateTime? earliestArrival;
  final TourHours hours;
  final bool openOnArrival;

  factory TourRouteStop.fromJson(Map json) {
    final spot = json['spot'] is Map ? json['spot'] as Map : const {};
    final leg = json['leg'] is Map ? json['leg'] as Map : const {};
    return TourRouteStop(
      sequence: int.tryParse('${json['sequence']}') ?? 0,
      spotId: int.tryParse('${spot['id']}') ?? 0,
      name: spot['name']?.toString() ?? '',
      legKm: double.tryParse('${leg['km']}') ?? 0,
      legMinutes: int.tryParse('${leg['minutes']}') ?? 0,
      earliestArrival: DateTime.tryParse('${json['earliest_arrival']}')?.toLocal(),
      hours: TourHours.fromJson(json['hours']),
      openOnArrival: json['open_on_arrival'] != false,
    );
  }
}

/// A warning from the server: "closed_on_arrival" or "travel_exceeds_package".
class TourWarning {
  const TourWarning({required this.type, required this.message, this.spotId});

  final String type;
  final String message;
  final int? spotId;

  bool get exceedsPackage => type == 'travel_exceeds_package';

  factory TourWarning.fromJson(Map json) => TourWarning(
        type: json['type']?.toString() ?? '',
        message: json['message']?.toString() ?? '',
        spotId: int.tryParse('${json['spot_id']}'),
      );
}

/// Where the tour ends and the ride there from the last spot (it counts in the package).
class TourRouteDropoff {
  const TourRouteDropoff({
    required this.legKm,
    required this.legMinutes,
    required this.sameAsPickup,
    this.earliestArrival,
  });

  final double legKm;
  final int legMinutes;
  final bool sameAsPickup;
  final DateTime? earliestArrival;

  static TourRouteDropoff? fromJson(dynamic json) {
    if (json is! Map) return null;
    final leg = json['leg'] is Map ? json['leg'] as Map : const {};
    return TourRouteDropoff(
      legKm: double.tryParse('${leg['km']}') ?? 0,
      legMinutes: int.tryParse('${leg['minutes']}') ?? 0,
      sameAsPickup: json['same_as_pickup'] == true,
      earliestArrival: DateTime.tryParse('${json['earliest_arrival']}')?.toLocal(),
    );
  }
}

/// GET /tour/route (and /tour/route/best-order): stops in order, totals, price, warnings.
class TourRoute {
  const TourRoute({
    required this.stops,
    required this.totalKm,
    required this.totalTravelMinutes,
    required this.packageMinutes,
    required this.timeLeftMinutes,
    required this.packageHours,
    required this.price,
    required this.warnings,
    this.savedMinutes,
    this.dropoff,
    this.partnerPayment,
  });

  final List<TourRouteStop> stops;
  final double totalKm;
  final int totalTravelMinutes;
  final int packageMinutes;
  final int timeLeftMinutes;
  final double packageHours;

  /// What everyone pays (package + shares), from Tour Settings.
  final double price;
  final List<TourWarning> warnings;

  /// Best order only: travel time saved against the order the customer had.
  final int? savedMinutes;

  /// The ride from the last spot to the drop-off (null from a server without drop-off).
  final TourRouteDropoff? dropoff;

  /// Partner accounts: the only way they can pay, "cash" or "wallet". Null = the customer chooses.
  final String? partnerPayment;

  /// The drop-off is outside the pickup's area: booking would be refused.
  TourWarning? get dropoffWarning {
    for (final warning in warnings) {
      if (warning.type == 'dropoff_outside_area') return warning;
    }
    return null;
  }

  List<int> get spotIds => [for (final stop in stops) stop.spotId];

  bool get exceedsPackage => warnings.any((warning) => warning.exceedsPackage);

  TourWarning? warningFor(int spotId) {
    for (final warning in warnings) {
      if (warning.spotId == spotId) return warning;
    }
    return null;
  }

  factory TourRoute.fromJson(Map json) {
    final price = json['price'] is Map ? json['price'] as Map : const {};
    final best = json['best_order'] is Map ? json['best_order'] as Map : null;
    return TourRoute(
      stops: [
        for (final row in (json['stops'] is List ? json['stops'] as List : const []))
          if (row is Map) TourRouteStop.fromJson(row),
      ],
      totalKm: double.tryParse('${json['total_km']}') ?? 0,
      totalTravelMinutes: int.tryParse('${json['total_travel_minutes']}') ?? 0,
      packageMinutes: int.tryParse('${json['package_minutes']}') ?? 0,
      timeLeftMinutes: int.tryParse('${json['time_left_minutes']}') ?? 0,
      packageHours: double.tryParse('${price['package_hours']}') ?? 0,
      price: double.tryParse('${price['total']}') ?? 0,
      warnings: [
        for (final row in (json['warnings'] is List ? json['warnings'] as List : const []))
          if (row is Map) TourWarning.fromJson(row),
      ],
      savedMinutes: best == null ? null : int.tryParse('${best['saved_minutes']}'),
      dropoff: TourRouteDropoff.fromJson(json['dropoff']),
      partnerPayment: json['partner_payment']?.toString(),
    );
  }
}
