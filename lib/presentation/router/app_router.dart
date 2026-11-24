import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/app_feedback.dart';
import '../../core/widgets/banorte_brand_header.dart';
import '../../core/widgets/responsive_shell.dart';
import '../providers/auth_provider.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/mfa_verify_screen.dart';
import '../screens/auth/recovery_2fa_screen.dart';
import '../screens/auth/register_onboarding_screen.dart';
import '../screens/catalog/catalog_screen.dart';
import '../screens/catalog/product_checkout_screen.dart';
import '../screens/dashboard/dashboard_screen.dart';
import '../screens/history/history_screen.dart';
import '../screens/profile/profile_screen.dart';

class _RouterRefreshBridge extends ChangeNotifier {
  void refresh() => notifyListeners();
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final bridge = _RouterRefreshBridge();
  ref.listen<AuthState>(authProvider, (_, _) => bridge.refresh());
  ref.onDispose(bridge.dispose);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: bridge,
    redirect: (context, state) {
      final authState = ref.read(authProvider);
      final location = state.matchedLocation;

      const publicAuthRoutes = {'/login', '/register', '/recovery-2fa'};

      switch (authState.status) {
        case AuthStatus.initializing:
          return location == '/splash' ? null : '/splash';
        case AuthStatus.unauthenticated:
          if (publicAuthRoutes.contains(location)) {
            return null;
          }
          return '/login';
        case AuthStatus.mfaRequired:
          return location == '/mfa' ? null : '/mfa';
        case AuthStatus.authenticated:
          if (location == '/splash' ||
              location == '/mfa' ||
              publicAuthRoutes.contains(location)) {
            return '/dashboard';
          }
          if (authState.session?.isAdmin == true && location == '/historial') {
            return '/dashboard';
          }
          return null;
      }
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                BanorteBrandLogo(),
                SizedBox(height: 24),
                AppLoadingView(message: 'Verificando sesión en servidor...'),
              ],
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/mfa',
        builder: (context, state) => const MfaVerifyScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterOnboardingScreen(),
      ),
      GoRoute(
        path: '/recovery-2fa',
        builder: (context, state) => const Recovery2faScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) {
          return _AuthenticatedShellHost(
            matchedLocation: state.matchedLocation,
            child: child,
          );
        },
        routes: [
          GoRoute(
            path: '/dashboard',
            builder: (context, state) => const DashboardScreen(),
          ),
          GoRoute(
            path: '/catalogo',
            builder: (context, state) => const CatalogScreen(),
            routes: [
              GoRoute(
                path: ':idServicio/:idProducto',
                builder: (context, state) => ProductCheckoutScreen(
                  idServicio: state.pathParameters['idServicio'] ?? '',
                  idProducto: state.pathParameters['idProducto'] ?? '',
                ),
              ),
            ],
          ),
          GoRoute(
            path: '/historial',
            builder: (context, state) => const HistoryScreen(),
          ),
          GoRoute(
            path: '/perfil',
            builder: (context, state) => const ProfileScreen(),
          ),
        ],
      ),
    ],
  );
});

class _AuthenticatedShellHost extends ConsumerWidget {
  const _AuthenticatedShellHost({
    required this.matchedLocation,
    required this.child,
  });

  final String matchedLocation;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authProvider).session;
    final isAdmin = session?.isAdmin == true;

    final items = <ShellNavItem>[
      const ShellNavItem(
        label: 'Inicio',
        icon: Icons.dashboard_outlined,
        selectedIcon: Icons.dashboard,
        route: '/dashboard',
      ),
      const ShellNavItem(
        label: 'Catálogo',
        icon: Icons.storefront_outlined,
        selectedIcon: Icons.storefront,
        route: '/catalogo',
      ),
      if (!isAdmin)
        const ShellNavItem(
          label: 'Historial',
          icon: Icons.receipt_long_outlined,
          selectedIcon: Icons.receipt_long,
          route: '/historial',
        ),
      const ShellNavItem(
        label: 'Perfil',
        icon: Icons.person_outline,
        selectedIcon: Icons.person,
        route: '/perfil',
      ),
    ];

    int selectedIndex = items.indexWhere((e) => matchedLocation.startsWith(e.route));
    if (selectedIndex < 0) selectedIndex = 0;

    return ResponsiveShell(
      items: items,
      selectedIndex: selectedIndex,
      onSelectRoute: (route) => context.go(route),
      userName: session?.nombreCompleto ?? 'Usuario',
      userEmail: session?.correo ?? '',
      userRole: session?.rol ?? 'ROLE_CLIENTE',
      onLogout: () async {
        final confirm = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Cerrar sesión'),
            content: const Text('¿Deseas cerrar tu sesión actual de forma segura?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Cancelar'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                style: ElevatedButton.styleFrom(minimumSize: const Size(120, 44)),
                child: const Text('Cerrar sesión'),
              ),
            ],
          ),
        );
        if (confirm == true) {
          await ref.read(authProvider.notifier).logout();
        }
      },
      child: child,
    );
  }
}
