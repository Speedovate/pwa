import 'package:pwa/constants/strings.dart';
import 'package:pwa/services/auth.service.dart';
import 'package:pwa/utils/functions.dart';

/// Tour is shown only when the server's home settings say so (missing = off). Partner
/// accounts also need "Partners can book tours" in Tour Settings.
bool tourEnabled() {
  final settings = AppStrings.homeSettingsObject;
  return isBool(settings?['tour_enabled']) &&
      (!isBool(AuthService.currentUser?.isProvider) || isBool(settings?['tour_partner_enabled']));
}

/// How many spots a customer can pick; the admin sets it (default 8).
int tourMaxSpots() {
  final value = int.tryParse('${AppStrings.homeSettingsObject?['tour_max_spots']}');
  return value == null || value < 1 ? 8 : value;
}

/// Opening hours for one day, as the server summarises them.
class TourHours {
  const TourHours({
    this.closed = false,
    this.allDay = true,
    this.label = 'Open 24 hours',
  });

  final bool closed;
  final bool allDay;
  final String label;

  factory TourHours.fromJson(dynamic json) {
    if (json is! Map) return const TourHours();
    return TourHours(
      closed: isBool(json['closed']),
      allDay: isBool(json['all_day']),
      label: json['label']?.toString() ?? '',
    );
  }
}

class TourDayHours {
  const TourDayHours(this.day, this.hours);

  /// "Monday" … "Sunday", or a date ("2026-12-25") for special dates.
  final String day;
  final TourHours hours;

  static List<TourDayHours> listFromJson(dynamic json, String key) {
    if (json is! List) return const [];
    return [
      for (final row in json)
        if (row is Map && row[key] != null)
          TourDayHours(row[key].toString(), TourHours.fromJson(row)),
    ];
  }
}

class TourSpot {
  const TourSpot({
    required this.id,
    required this.name,
    this.address,
    this.latitude,
    this.longitude,
    this.shortDescription = '',
    this.description = '',
    this.cover,
    this.openNow = true,
    this.today = const TourHours(),
    this.gallery = const [],
    this.weeklyHours = const [],
    this.specialDates = const [],
  });

  final int id;
  final String name;
  final String? address;
  final double? latitude;
  final double? longitude;
  final String shortDescription;

  /// Full description; only in the details response.
  final String description;
  final String? cover;
  final bool openNow;
  final TourHours today;
  final List<String> gallery;
  final List<TourDayHours> weeklyHours;
  final List<TourDayHours> specialDates;

  /// Closed all day today: shown greyed out and can't be picked.
  bool get closedToday => today.closed;

  /// Cover first, then the gallery, without repeats.
  List<String> get images => {if (cover != null) cover!, ...gallery}.toList();

  factory TourSpot.fromJson(Map<String, dynamic> json) => TourSpot(
        id: int.tryParse('${json['id']}') ?? 0,
        name: json['name']?.toString() ?? '',
        address: json['address']?.toString(),
        latitude: double.tryParse('${json['latitude']}'),
        longitude: double.tryParse('${json['longitude']}'),
        shortDescription: json['short_description']?.toString() ?? '',
        description: json['description']?.toString() ?? '',
        cover: _url(json['cover']),
        openNow: json['open_now'] == null || isBool(json['open_now']),
        today: TourHours.fromJson(json['today']),
        gallery: [
          if (json['gallery'] is List)
            for (final url in json['gallery'] as List)
              if (_url(url) != null) _url(url)!,
        ],
        weeklyHours: TourDayHours.listFromJson(json['weekly_hours'], 'day'),
        specialDates: TourDayHours.listFromJson(json['special_dates'], 'date'),
      );

  static String? _url(dynamic value) {
    final url = value?.toString().trim() ?? '';
    return url.isEmpty || url == 'null' ? null : url;
  }
}
