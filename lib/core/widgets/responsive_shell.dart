import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/banorte_theme.dart';
import 'banorte_brand_header.dart';
import 'status_badge.dart';

class ShellNavItem {
  const ShellNavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.route,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final String route;
}

class ResponsiveShell extends StatelessWidget {
  const ResponsiveShell({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelectRoute,
    required this.userName,
    required this.userEmail,
    required this.userRole,
    required this.onLogout,
    required this.child,
  });

  final List<ShellNavItem> items;
  final int selectedIndex;
  final ValueChanged<String> onSelectRoute;
  final String userName;
  final String userEmail;
  final String userRole;
  final VoidCallback onLogout;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDesktop = BanorteBreakpoints.isDesktop(context);
    final isTablet = BanorteBreakpoints.isTablet(context);

    if (isDesktop) {
      return Scaffold(
        body: Row(
          children: [
            Container(
              width: 264,
              color: BanorteColors.charcoal,
              child: SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Padding(
                      padding: EdgeInsets.fromLTRB(20, 22, 20, 18),
                      child: BanorteBrandLogo(dark: true),
                    ),
                    const Divider(color: Colors.white12),
                    const SizedBox(height: 12),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        itemCount: items.length,
                        itemBuilder: (context, idx) {
                          final item = items[idx];
                          final selected = idx == selectedIndex;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: ListTile(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              tileColor: selected
                                  ? BanorteColors.crimson
                                  : Colors.transparent,
                              leading: Icon(
                                selected ? item.selectedIcon : item.icon,
                                color: selected ? Colors.white : Colors.white70,
                              ),
                              title: Text(
                                item.label,
                                style: TextStyle(
                                  color: selected ? Colors.white : Colors.white70,
                                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                                  fontSize: 14,
                                ),
                              ),
                              onTap: () => onSelectRoute(item.route),
                            ),
                          );
                        },
                      ),
                    ),
                    const Divider(color: Colors.white12),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (userRole == 'ROLE_ADMIN') ...[
                            const StatusBadge(
                              label: 'ADMIN',
                              color: Colors.white,
                              backgroundColor: BanorteColors.charcoalLight,
                            ),
                            const SizedBox(height: 10),
                          ],
                          Text(
                            userName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            userEmail,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: onLogout,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: const BorderSide(color: Colors.white24),
                              ),
                              icon: const Icon(Icons.logout, size: 18),
                              label: const Text('Cerrar sesión'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Container(
                color: BanorteColors.surfaceBg,
                child: child,
              ),
            ),
          ],
        ),
      );
    }

    if (isTablet) {
      return Scaffold(
        appBar: AppBar(
          backgroundColor: BanorteColors.charcoal,
          foregroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          systemOverlayStyle: SystemUiOverlayStyle.light,
          title: const BanorteBrandLogo(dark: true),
        ),
        body: Row(
          children: [
            NavigationRail(
              backgroundColor: BanorteColors.charcoal,
              selectedIndex: selectedIndex.clamp(0, items.length - 1),
              onDestinationSelected: (idx) => onSelectRoute(items[idx].route),
              labelType: NavigationRailLabelType.all,
              indicatorColor: BanorteColors.crimson,
              selectedIconTheme: const IconThemeData(color: Colors.white),
              unselectedIconTheme: const IconThemeData(color: Colors.white70),
              selectedLabelTextStyle: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
              unselectedLabelTextStyle: const TextStyle(
                color: Colors.white70,
                fontWeight: FontWeight.w500,
              ),
              destinations: items
                  .map(
                    (e) => NavigationRailDestination(
                      icon: Icon(e.icon),
                      selectedIcon: Icon(e.selectedIcon),
                      label: Text(e.label),
                    ),
                  )
                  .toList(),
            ),
            const VerticalDivider(width: 1),
            Expanded(child: child),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: BanorteColors.charcoal,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        title: const BanorteBrandLogo(dark: true),
      ),
      body: child,
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarThemeData(
          backgroundColor: BanorteColors.charcoal,
          surfaceTintColor: Colors.transparent,
          indicatorColor: BanorteColors.crimson,
          labelTextStyle: WidgetStateProperty.resolveWith(
            (states) => TextStyle(
              fontSize: 12,
              fontWeight: states.contains(WidgetState.selected)
                  ? FontWeight.w700
                  : FontWeight.w500,
              color: states.contains(WidgetState.selected)
                  ? Colors.white
                  : Colors.white70,
            ),
          ),
          iconTheme: WidgetStateProperty.resolveWith(
            (states) => IconThemeData(
              color: states.contains(WidgetState.selected)
                  ? Colors.white
                  : Colors.white70,
            ),
          ),
        ),
        child: NavigationBar(
          selectedIndex: selectedIndex.clamp(0, items.length - 1),
          onDestinationSelected: (idx) => onSelectRoute(items[idx].route),
          destinations: items
              .map(
                (e) => NavigationDestination(
                  icon: Icon(e.icon),
                  selectedIcon: Icon(e.selectedIcon),
                  label: e.label,
                ),
              )
              .toList(),
        ),
      ),
    );
  }
}
