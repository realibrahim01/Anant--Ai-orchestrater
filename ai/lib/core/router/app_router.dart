import 'package:flutter/material.dart';
import '../../features/shell/app_shell.dart';
import '../../features/chat/screens/chat_screen.dart';
import '../../features/timeline/screens/timeline_screen.dart';
import '../../features/workspace/screens/workspace_screen.dart';
import '../../features/memory/screens/memory_screen.dart';
import '../../features/settings/screens/settings_screen.dart';

// Simple in-app navigation using IndexedStack — no go_router dependency for MVP
// AppRouter exposes the root MaterialApp routerConfig-compatible config
// For the MVP, we use a simple navigator with named routes.

final appRouter = _buildRouter();

MaterialApp Function(Widget child)? _routerWrapper;

RouteObserver<ModalRoute<void>> routeObserver = RouteObserver<ModalRoute<void>>();

/// Simple named-route router for the MVP desktop app.
RouterConfig<Object> _buildRouter() {
  return RouterConfig(
    routerDelegate: _AnantRouterDelegate(),
    routeInformationParser: _AnantRouteInformationParser(),
  );
}

class _AnantRouteInformationParser
    extends RouteInformationParser<String> {
  @override
  Future<String> parseRouteInformation(
      RouteInformation routeInformation) async {
    return routeInformation.uri.toString();
  }

  @override
  RouteInformation restoreRouteInformation(String configuration) {
    return RouteInformation(uri: Uri.parse(configuration));
  }
}

class _AnantRouterDelegate extends RouterDelegate<String>
    with ChangeNotifier, PopNavigatorRouterDelegateMixin<String> {
  @override
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    return Navigator(
      key: navigatorKey,
      observers: [routeObserver],
      pages: const [
        MaterialPage(child: AppShell()),
      ],
      onDidRemovePage: (page) {},
    );
  }

  @override
  Future<void> setNewRoutePath(String configuration) async {}
}
