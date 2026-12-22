import 'package:flutter/material.dart';
import 'package:pwa/widgets/button.widget.dart';
import 'package:pwa/widgets/list_tile.widget.dart';

const _navy = Color(0xFF030744);

/// The side menu: profile, History, Settings, Assistance, TODA Load and the app
/// version. Used by the map screen and the new home, so both menus stay the same.
/// It only shows what it's given; each screen decides what the items do.
class HomeDrawer extends StatelessWidget {
  const HomeDrawer({
    super.key,
    required this.avatar,
    required this.isLoggedIn,
    required this.isProvider,
    required this.name,
    required this.code,
    required this.versionLabel,
    required this.onProfileTap,
    required this.onProfileLongPress,
    required this.onAssistance,
    required this.onVersion,
    this.onHistory,
    this.onSettings,
    this.onLoad,
  });

  final Widget avatar;
  final bool isLoggedIn;

  /// Partners get a blue ring around their photo.
  final bool isProvider;
  final String name;
  final String code;
  final String versionLabel;
  final VoidCallback onProfileTap;
  final VoidCallback onProfileLongPress;
  final VoidCallback onAssistance;
  final VoidCallback onVersion;

  /// Null hides the item (History and Settings need a login; TODA Load also
  /// hides in review mode).
  final VoidCallback? onHistory;
  final VoidCallback? onSettings;
  final VoidCallback? onLoad;

  @override
  Widget build(BuildContext context) {
    final onHistory = this.onHistory;
    final onSettings = this.onSettings;
    final onLoad = this.onLoad;
    return Container(
      color: Colors.white,
      child: Padding(
        padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
        child: Column(
          children: [
            WidgetButton(
              borderRadius: 0,
              suppressInteraction: true,
              onTap: onProfileTap,
              onLongPress: onProfileLongPress,
              child: Padding(
                padding: const EdgeInsets.only(top: 18, left: 18, right: 12, bottom: 18),
                child: Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      padding: EdgeInsets.all(isProvider ? 2 : 0),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: isProvider ? Border.all(color: const Color(0xFF007BFF), width: 2) : null,
                      ),
                      child: ClipOval(child: SizedBox(width: 50, height: 50, child: avatar)),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isLoggedIn ? name : "Login account",
                            style: const TextStyle(
                              height: 1.05,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: _navy,
                            ),
                          ),
                          if (isLoggedIn) ...[
                            const SizedBox(height: 4),
                            Container(
                              decoration: BoxDecoration(
                                border: Border.all(color: _navy),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 8),
                                child: Text(
                                  code,
                                  style: const TextStyle(height: 1.05, fontSize: 12, color: _navy),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 15),
                    const Icon(Icons.chevron_right, color: _navy, size: 25),
                  ],
                ),
              ),
            ),
            Divider(height: 1, thickness: 1, color: _navy.withValues(alpha: 0.1)),
            if (onHistory != null)
              ListTileWidget(
                leading: const Icon(Icons.history, color: _navy),
                title: const Text("History", style: TextStyle(color: _navy, fontSize: 15)),
                onTap: onHistory,
              ),
            if (onSettings != null)
              ListTileWidget(
                leading: const Icon(Icons.settings_outlined, color: _navy),
                title: const Text("Settings", style: TextStyle(color: _navy)),
                onTap: onSettings,
              ),
            ListTileWidget(
              leading: const Icon(Icons.headset_mic_outlined, color: _navy),
              title: const Text("Assistance", style: TextStyle(color: _navy)),
              onTap: onAssistance,
            ),
            if (onLoad != null)
              ListTileWidget(
                contentPadding: const EdgeInsets.only(left: 18, right: 16, top: 16, bottom: 16),
                leading: Padding(
                  padding: const EdgeInsets.only(right: 2),
                  child: Container(
                    width: 21,
                    height: 21,
                    decoration: BoxDecoration(
                      border: Border.all(color: _navy, width: 2),
                      borderRadius: const BorderRadius.all(Radius.circular(1000)),
                    ),
                    child: const Center(
                      child: Padding(
                        padding: EdgeInsets.only(left: 0.5),
                        child: Text(
                          "₱",
                          style: TextStyle(height: 1, fontSize: 15, fontWeight: FontWeight.bold, color: _navy),
                        ),
                      ),
                    ),
                  ),
                ),
                title: const Text("TODA Load", style: TextStyle(color: _navy)),
                onTap: onLoad,
              ),
            ListTileWidget(
              leading: const Icon(Icons.code, color: _navy),
              title: Text(versionLabel, style: const TextStyle(color: _navy)),
              onTap: onVersion,
            ),
          ],
        ),
      ),
    );
  }
}
