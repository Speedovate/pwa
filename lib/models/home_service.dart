/// One tile in the new home's service grid, from home settings → "services"
/// (the admin's "Home services" card).
class HomeService {
  const HomeService({
    required this.key,
    required this.label,
    required this.status,
    this.badge,
    this.sort = 0,
  });

  /// tricycle, tour, ride, delivery, errand, eat_out.
  final String key;
  final String label;

  /// live or soon (the server leaves out services that are off).
  final String status;

  /// "NEW" shows a NEW badge; SOON tiles always show SOON.
  final String? badge;
  final int sort;

  static const knownKeys = {'tricycle', 'tour', 'ride', 'delivery', 'errand', 'eat_out'};
  static const tricycle = HomeService(key: 'tricycle', label: 'Tricycle', status: 'live', sort: 1);

  bool get isSoon => status == 'soon';

  /// Badge text on the tile, or null.
  String? get badgeLabel => isSoon ? 'SOON' : (badge?.toUpperCase() == 'NEW' ? 'NEW' : null);

  /// The grid's services: live first, then SOON, each in the admin's order.
  /// Unknown keys and bad rows are skipped. Missing or empty list (older
  /// backend, no network) → Tricycle only. Review mode → Tricycle only.
  /// Tour also needs `tourEnabled` (the server already checks; this keeps a
  /// stale list from showing it).
  static List<HomeService> listFrom(
    dynamic settings, {
    bool reviewMode = false,
    bool tourEnabled = false,
  }) {
    if (reviewMode) return const [tricycle];
    final raw = settings is Map ? settings['services'] : null;
    final services = <HomeService>[];
    if (raw is List) {
      for (final row in raw) {
        if (row is! Map) continue;
        final key = row['key']?.toString() ?? '';
        final status = row['status']?.toString() ?? '';
        if (!knownKeys.contains(key) || (status != 'live' && status != 'soon')) continue;
        if (key == 'tour' && !tourEnabled) continue;
        if (services.any((s) => s.key == key)) continue;
        final label = row['label']?.toString().trim() ?? '';
        services.add(HomeService(
          key: key,
          label: label.isEmpty ? key : label,
          status: status,
          badge: row['badge']?.toString(),
          sort: int.tryParse('${row['sort']}') ?? 0,
        ));
      }
    }
    if (!services.any((s) => !s.isSoon)) return const [tricycle];
    int bySort(HomeService a, HomeService b) => a.sort.compareTo(b.sort);
    return [
      ...services.where((s) => !s.isSoon).toList()..sort(bySort),
      ...services.where((s) => s.isSoon).toList()..sort(bySort),
    ];
  }
}
