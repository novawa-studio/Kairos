import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:kairos/layers/functional/Accounts/presentation/invitation_screen.dart';
import 'package:kairos/layers/functional/Accounts/presentation/login_screen.dart';
import 'package:kairos/layers/functional/Accounts/presentation/novawa_link_screen.dart';
import 'package:kairos/layers/functional/Dashboard/presentation/dashboard_screen.dart';
import 'package:kairos/layers/functional/Debts/presentation/debts_screen.dart';
import 'package:kairos/layers/functional/Deliveries/presentation/deliveries_screen.dart';
import 'package:kairos/layers/functional/Locations/presentation/locations_screen.dart';
import 'package:kairos/layers/functional/Persons/presentation/persons_screen.dart';
import 'package:kairos/layers/functional/Products/presentation/product_screen.dart';
import 'package:kairos/layers/functional/Purchases/presentation/add_screen.dart';
import 'package:kairos/layers/functional/Purchases/presentation/scan_screen.dart';
import 'package:kairos/layers/functional/Sales/presentation/new_sale_screen.dart';
import 'package:kairos/layers/functional/Sales/presentation/sales_screen.dart';
import 'package:kairos/layers/functional/Settings/presentation/condition_mappings_screen.dart';
import 'package:kairos/layers/functional/Settings/presentation/settings_screen.dart';
import 'package:kairos/layers/functional/Stock/presentation/stock_item_screen.dart';
import 'package:kairos/layers/functional/Stock/presentation/stock_list_screen.dart';
import 'package:kairos/layers/technical/AppShell/main_shell.dart';
import 'package:kairos/layers/technical/Session/session_cubit.dart';
import 'package:kairos/layers/technical/Session/session_repository.dart';

const String loginPath = '/connexion';
const String novawaLinkPath = '/lier-novawa';
const String invitationPath = '/invitation';
const String restoringPath = '/chargement';

const Set<String> _signedOutPaths = {loginPath, novawaLinkPath, invitationPath};

bool _isSignedOutPath(String path) => _signedOutPaths.contains(path) || path.startsWith('$invitationPath/');

String? decideRedirect(SessionState sessionState, String requestedPath) {
  return switch (sessionState) {
    SessionRestoring() => requestedPath == restoringPath ? null : restoringPath,
    SessionSignedOut() => _isSignedOutPath(requestedPath) ? null : loginPath,
    SessionSignedIn() => requestedPath == restoringPath || _isSignedOutPath(requestedPath) ? '/' : null,
  };
}

class _SessionChangeNotifier extends ChangeNotifier {
  _SessionChangeNotifier(Stream<SessionState> sessionStates) {
    _subscription = sessionStates.listen((_) => notifyListeners());
  }

  late final StreamSubscription<SessionState> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

GoRouter buildAppRouter(SessionCubit sessionCubit) => GoRouter(
      initialLocation: '/',
      refreshListenable: _SessionChangeNotifier(sessionCubit.stream),
      redirect: (context, routerState) => decideRedirect(sessionCubit.state, routerState.uri.path),
      routes: [
        GoRoute(path: restoringPath, builder: (context, routerState) => const Scaffold(body: Center(child: CircularProgressIndicator()))),
        GoRoute(path: loginPath, builder: (context, routerState) => const LoginScreen()),
        GoRoute(
          path: novawaLinkPath,
          builder: (context, routerState) => NovawaLinkScreen(pendingLink: routerState.extra is NovawaLinkRequired ? routerState.extra! as NovawaLinkRequired : null),
        ),
        GoRoute(path: invitationPath, builder: (context, routerState) => const InvitationScreen()),
        GoRoute(
          path: '$invitationPath/:code',
          builder: (context, routerState) => InvitationScreen(invitationCode: routerState.pathParameters['code']),
        ),
        ShellRoute(
          builder: (context, routerState, child) => MainShell(currentPath: routerState.uri.path, child: child),
          routes: [
            GoRoute(path: '/', builder: (context, routerState) => const DashboardScreen()),
            GoRoute(
              path: '/stock',
              builder: (context, routerState) => StockListScreen(queryParameters: routerState.uri.queryParameters),
              routes: [
                GoRoute(path: ':id', builder: (context, routerState) => StockItemScreen(stockItemId: routerState.pathParameters['id']!)),
              ],
            ),
            GoRoute(path: '/produits/:id', builder: (context, routerState) => ProductScreen(productId: routerState.pathParameters['id']!)),
            GoRoute(
              path: '/ajouter',
              builder: (context, routerState) => AddScreen(queryParameters: routerState.uri.queryParameters),
              routes: [
                GoRoute(path: 'scan', builder: (context, routerState) => ScanScreen(queryParameters: routerState.uri.queryParameters)),
              ],
            ),
            GoRoute(
              path: '/ventes',
              builder: (context, routerState) => const SalesScreen(),
              routes: [
                GoRoute(path: 'nouvelle', builder: (context, routerState) => NewSaleScreen(queryParameters: routerState.uri.queryParameters)),
              ],
            ),
            GoRoute(path: '/livraisons', builder: (context, routerState) => const DeliveriesScreen()),
            GoRoute(path: '/dettes', builder: (context, routerState) => const DebtsScreen()),
            GoRoute(path: '/lieux', builder: (context, routerState) => const LocationsScreen()),
            GoRoute(path: '/personnes', builder: (context, routerState) => const PersonsScreen()),
            GoRoute(
              path: '/reglages',
              builder: (context, routerState) => SettingsScreen(queryParameters: routerState.uri.queryParameters),
              routes: [
                GoRoute(path: 'correspondances', builder: (context, routerState) => const ConditionMappingsScreen()),
              ],
            ),
          ],
        ),
      ],
    );
