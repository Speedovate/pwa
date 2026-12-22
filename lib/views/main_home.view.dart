import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:pwa/constants/strings.dart';
import 'package:pwa/models/home_service.dart';
import 'package:pwa/services/auth.service.dart';
import 'package:pwa/utils/data.dart';
import 'package:pwa/utils/functions.dart';
import 'package:pwa/utils/order_status_style.dart';
import 'package:pwa/view_models/home.vm.dart';
import 'package:pwa/view_models/main_home.vm.dart';
import 'package:pwa/views/history.view.dart';
import 'package:pwa/views/home.view.dart';
import 'package:pwa/views/load.view.dart';
import 'package:pwa/views/login.view.dart';
import 'package:pwa/views/profile.view.dart';
import 'package:pwa/views/settings.view.dart';
import 'package:pwa/views/tour/tour_spots.view.dart';
import 'package:pwa/widgets/current_user_avatar.widget.dart';
import 'package:pwa/widgets/home/home_drawer.widget.dart';
import 'package:pwa/widgets/home/home_search_bar.widget.dart';
import 'package:pwa/widgets/home/load_chip.widget.dart';
import 'package:pwa/widgets/home/ongoing_trip_bar.widget.dart';
import 'package:pwa/widgets/home/promo_banner_card.widget.dart';
import 'package:pwa/widgets/home/service_grid.widget.dart';
import 'package:pwa/widgets/home/service_tile.widget.dart';
import 'package:stacked/stacked.dart';
import 'package:url_launcher/url_launcher.dart';

const _navy = Color(0xFF030744);
const _tourGreen = Color(0xFF0B6B37);

/// How each service looks on the grid (colours from the agreed home design).
const _serviceLooks = <String, (IconData, Color, Color)>{
  'tricycle': (Icons.electric_rickshaw_outlined, Color(0xFF007BFF), Color(0xFFEAF1FE)),
  'tour': (Icons.explore_outlined, _tourGreen, Color(0xFFE3F5EA)),
  'ride': (Icons.two_wheeler_rounded, Color(0xFF5B3DB5), Color(0xFFF1ECFB)),
  'delivery': (Icons.local_shipping_outlined, Color(0xFF9A4A00), Color(0xFFFFF4E5)),
  'errand': (Icons.inventory_2_outlined, Color(0xFF9A4A00), Color(0xFFFFF4E5)),
  'eat_out': (Icons.restaurant_outlined, Color(0xFFB3261E), Color(0xFFFDECEA)),
};

/// The new home page: menu, Load, "Where to go?", services, Tour, recent places.
/// A trip in progress opens the trip screen straight away.
class MainHomeView extends StatefulWidget {
  const MainHomeView({super.key, this.viewModel});

  /// For tests; the app lets the screen make its own.
  final MainHomeViewModel? viewModel;

  @override
  State<MainHomeView> createState() => _MainHomeViewState();
}

class _MainHomeViewState extends State<MainHomeView> {
  late final MainHomeViewModel vm = widget.viewModel ?? MainHomeViewModel();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _openingTrip = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_start()));
  }

  @override
  void dispose() {
    if (widget.viewModel == null) vm.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    unawaited(vm.refreshSettings());
    final ongoing = await vm.loadOngoingOrder();
    if (!mounted) return;
    if (ongoing != null) {
      await _openTrip();
      return;
    }
    unawaited(vm.refreshBalance());
  }

  /// Back from the map screen (or another page): refresh what may have changed.
  Future<void> _refresh() async {
    await Future.wait([vm.refreshSettings(), vm.loadOngoingOrder(), vm.refreshBalance()]);
  }

  Future<T?> _push<T>(Widget page) => Navigator.of(context).push<T>(
        PageRouteBuilder<T>(
          pageBuilder: (_, __, ___) => page,
          transitionDuration: Duration.zero,
          reverseTransitionDuration: Duration.zero,
        ),
      );

  /// Opens the Tricycle screen exactly as it is today (unchanged), then refreshes.
  Future<void> _openBooking() async {
    if (!AuthService.isLoggedIn()) {
      await _push<void>(const LoginView());
      return;
    }
    await _push<void>(const HomeView());
    if (mounted) await _refresh();
  }

  Future<void> _openTrip() async {
    if (_openingTrip) return;
    _openingTrip = true;
    await _push<void>(const HomeView());
    _openingTrip = false;
    if (mounted) await _refresh();
  }

  Future<void> _openTour() async {
    if (!AuthService.isLoggedIn()) {
      await _push<void>(const LoginView());
      return;
    }
    await Navigator.of(context).push<void>(MaterialPageRoute<void>(builder: (_) => TourSpotsView(onBooked: _tourBooked)));
    if (!mounted) return;
    // A booked tour comes back here: show its trip (driver search, then the ride).
    final ongoing = await vm.loadOngoingOrder();
    if (!mounted) return;
    if (ongoing != null) {
      await _openTrip();
    } else {
      unawaited(vm.refreshBalance());
    }
  }

  /// A driver accepted the tour: close the tour pages and open the trip in one step.
  /// (_openTour then finds the trip already open and does nothing more.)
  void _tourBooked() {
    Navigator.of(context).popUntil((route) => route.isFirst);
    unawaited(_openTrip());
  }

  void _comingSoon(String label) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text('$label is coming soon.')));
  }

  void _openService(HomeService service) {
    if (service.isSoon) return _comingSoon(service.label);
    switch (service.key) {
      // Errand and Eat Out are picked on the Tricycle screen (More Services).
      case 'tricycle' || 'errand' || 'eat_out':
        unawaited(_openBooking());
      case 'tour':
        unawaited(_openTour());
      default:
        // Ride and Delivery have no flow yet, even if switched to live.
        _comingSoon(service.label);
    }
  }

  // ---------- side menu ----------

  Future<void> _closeDrawerThen(Future<void> Function() action) async {
    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) Navigator.of(context).pop();
    await action();
  }

  /// History, as in the Tricycle screen's menu. Rebook / Reverse there opens the Tricycle
  /// screen with that route.
  Future<void> _openHistory() async {
    // History needs the Tricycle screen's view model (to block Rebook during a trip); a light one
    // with the current trip is enough here.
    final history = HomeViewModel()..ongoingOrder = vm.ongoingOrder;
    final selection = await _push<dynamic>(HistoryView(history));
    history.dispose();
    if (!mounted || selection is! Map<String, dynamic>) return;
    await _push<void>(HomeView(historyRoute: selection));
    if (mounted) await _refresh();
  }

  Widget _drawer() {
    final loggedIn = AuthService.isLoggedIn();
    final user = AuthService.currentUser;
    return Drawer(
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      child: HomeDrawer(
        avatar: CurrentUserAvatar(photoUrl: user?.cPhoto ?? '', createdAt: user?.createdAt),
        isLoggedIn: loggedIn,
        isProvider: isBool(user?.isProvider),
        name: loggedIn ? capitalizeWords('${user?.name}') : '',
        code: lowerCase(user?.code),
        versionLabel: 'Version ${version ?? "1.0.0"} (${versionCode ?? "1"})',
        onProfileTap: () => _closeDrawerThen(() async {
          if (!AuthService.isLoggedIn()) {
            await _push<void>(const LoginView());
            return;
          }
          agreed = false;
          selfieFile = null;
          await _push<void>(const ProfileView());
          if (mounted) setState(() {});
        }),
        onProfileLongPress: () {
          if (!AuthService.isLoggedIn()) return;
          copyToClipboardWeb(lowerCase(AuthService.currentUser?.code));
          Get.back();
          showSuccess('Copied to clipboard.');
        },
        onHistory: loggedIn ? () => _closeDrawerThen(_openHistory) : null,
        onSettings: loggedIn ? () => _closeDrawerThen(() => _push<void>(const SettingsView())) : null,
        onAssistance: () => _closeDrawerThen(() => showFacebookSupportDialog(context)),
        onLoad: loggedIn && !AuthService.inReviewMode()
            ? () => _closeDrawerThen(() async {
                  await _push<void>(const LoadView());
                  if (mounted) setState(() {});
                })
            : null,
        onVersion: () async {
          if (kIsWeb && AuthService.device() == 'huawei') {
            await refreshWebAppWithCacheBust();
            return;
          }
          await launchUrl(Uri.parse('https://ppctoda.com'), mode: LaunchMode.externalApplication);
        },
      ),
    );
  }

  // ---------- page ----------

  static String _greeting(DateTime now) => now.hour < 12
      ? 'Good morning!'
      : now.hour < 18
          ? 'Good afternoon!'
          : 'Good evening!';

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<MainHomeViewModel>.reactive(
      viewModelBuilder: () => vm,
      disposeViewModel: false,
      builder: (context, vm, _) {
        final loggedIn = AuthService.isLoggedIn();
        return Scaffold(
          key: _scaffoldKey,
          backgroundColor: Colors.white,
          drawer: _drawer(),
          body: RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                _Header(
                  greeting: _greeting(DateTime.now()),
                  onMenu: () => _scaffoldKey.currentState?.openDrawer(),
                  load: !loggedIn || AuthService.inReviewMode()
                      ? null
                      : ValueListenableBuilder(
                          valueListenable: loadBalanceNotifier,
                          builder: (context, load, _) => LoadChip(
                            balanceText: load?.balance == null ? '₱•••' : '₱${load!.balance!.toStringAsFixed(0)}',
                            onTap: () async {
                              await _push<void>(const LoadView());
                              if (mounted) setState(() {});
                            },
                          ),
                        ),
                ),
                Transform.translate(
                  offset: const Offset(0, -28),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: HomeSearchBar(onTap: _openBooking),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (vm.ongoingOrder != null) ...[
                        OngoingTripBar(
                          status: orderStatusLabel(
                            vm.ongoingOrder!.status,
                            hasAssignedDriver: vm.ongoingOrder!.hasAssignedDriver,
                          ),
                          onTap: _openTrip,
                        ),
                        const SizedBox(height: 20),
                      ],
                      const _SectionTitle('Services'),
                      const SizedBox(height: 14),
                      ServiceGrid(children: _tiles(vm.services)),
                      if (vm.showTourBanner) ...[
                        const SizedBox(height: 24),
                        _tourBanner(),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  List<Widget> _tiles(List<HomeService> services) {
    return [
      for (final service in services)
        ServiceTile(
          icon: (_serviceLooks[service.key] ?? _serviceLooks['tricycle']!).$1,
          iconColor: (_serviceLooks[service.key] ?? _serviceLooks['tricycle']!).$2,
          background: (_serviceLooks[service.key] ?? _serviceLooks['tricycle']!).$3,
          label: service.label,
          badge: service.badgeLabel,
          badgeColor: service.isSoon ? const Color(0xFF4A4F7A) : const Color(0xFF007BFF),
          onTap: () => _openService(service),
        ),
    ];
  }

  Widget _tourBanner() {
    final settings = AppStrings.homeSettingsObject;
    final hours = int.tryParse('${settings?['tour_package_hours']}') ?? 5;
    final price = double.tryParse('${settings?['tour_price']}');
    return PromoBannerCard(
      eyebrow: 'NEW · TOUR',
      title: 'See the city in $hours hours',
      text: price == null || price <= 0
          ? 'Your own driver, your own spots.'
          : 'Your own driver, your own spots. ₱${NumberFormat('#,##0').format(price)}',
      background: _tourGreen,
      onTap: _openTour,
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.greeting, required this.onMenu, required this.load});

  final String greeting;
  final VoidCallback onMenu;
  final Widget? load;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _navy,
      padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 16, 20, 52),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Semantics(
                button: true,
                label: 'Menu',
                child: Material(
                  color: Colors.white.withValues(alpha: 0.12),
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: onMenu,
                    child: const SizedBox.square(
                      dimension: 45,
                      child: Icon(Icons.menu_rounded, color: Colors.white),
                    ),
                  ),
                ),
              ),
              const Spacer(),
              if (load != null) load!,
            ],
          ),
          const SizedBox(height: 18),
          Text(greeting, style: const TextStyle(color: Color(0xFFC9D3F2), fontSize: 14)),
          const SizedBox(height: 4),
          const Text(
            'What do you need today?',
            style: TextStyle(color: Colors.white, fontSize: 24, height: 1.2, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: const TextStyle(color: _navy, fontSize: 16, fontWeight: FontWeight.w700));
}
