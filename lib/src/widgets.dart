import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'navigator.dart';

/// Makes a SmartNavigator available to the widgets below it.
class SmartNavScope extends InheritedWidget {
  const SmartNavScope({super.key, required this.nav, required super.child});
  final SmartNavigator nav;

  static SmartNavigator? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<SmartNavScope>()?.nav;

  @override
  bool updateShouldNotify(SmartNavScope oldWidget) => nav != oldWidget.nav;
}

extension SmartNavContext on BuildContext {
  /// The nearest navigator (the tab's one inside a tab).
  SmartNavigator get nav => SmartNavScope.maybeOf(this)!;
}

/// MaterialApp already wired to a SmartNavigator.
class SmartApp extends StatelessWidget {
  const SmartApp({
    super.key,
    required this.nav,
    this.initialRoute = '/',
    this.theme,
    this.title = '',
  });

  final SmartNavigator nav;
  final String initialRoute;
  final ThemeData? theme;
  final String title;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: title,
        theme: theme,
        navigatorKey: nav.key,
        navigatorObservers: [nav.observer],
        initialRoute: initialRoute,
        onGenerateInitialRoutes: nav.initialRoutes,
        onGenerateRoute: nav.onGenerateRoute,
        builder: (context, child) => SmartNavScope(nav: nav, child: child!),
      );
}

class SmartTab {
  const SmartTab({
    required this.nav,
    required this.root,
    required this.icon,
    required this.label,
  });

  final SmartNavigator nav;
  final String root;
  final IconData icon;
  final String label;
}

/// Bottom navigation where each tab keeps its own stack. Needs 2+ tabs.
class SmartTabScaffold extends StatefulWidget {
  const SmartTabScaffold({super.key, required this.tabs});
  final List<SmartTab> tabs;

  @override
  State<SmartTabScaffold> createState() => _SmartTabScaffoldState();
}

class _SmartTabScaffoldState extends State<SmartTabScaffold> {
  int _index = 0;
  final Set<int> _visited = {0};

  void _select(int i) {
    if (i == _index) {
      widget.tabs[i].nav.popToRoot();
      return;
    }
    setState(() {
      _index = i;
      _visited.add(i);
    });
  }

  // Order: screen in tab -> first tab -> previous screen / exit app.
  Future<void> _onBack(bool didPop, Object? result) async {
    if (didPop) return;
    if (await widget.tabs[_index].nav.back()) return;
    if (!mounted) return;
    if (_index != 0) {
      _select(0);
      return;
    }
    final outer = Navigator.of(context);
    if (outer.canPop()) {
      outer.pop();
    } else {
      SystemNavigator.pop();
    }
  }

  Widget _tab(SmartTab tab) {
    final outer = SmartNavScope.maybeOf(context);
    if (outer != tab.nav) tab.nav.parent = outer;
    return SmartNavScope(
      nav: tab.nav,
      child: Navigator(
        key: tab.nav.key,
        observers: [tab.nav.observer],
        initialRoute: tab.root,
        onGenerateInitialRoutes: (_, name) => tab.nav.initialRoutes(name),
        onGenerateRoute: tab.nav.onGenerateRoute,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: false,
        onPopInvokedWithResult: _onBack,
        child: Scaffold(
          body: IndexedStack(
            index: _index,
            children: [
              for (var i = 0; i < widget.tabs.length; i++)
                _visited.contains(i)
                    ? _tab(widget.tabs[i])
                    : const SizedBox.shrink(),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: _select,
            destinations: [
              for (final t in widget.tabs)
                NavigationDestination(icon: Icon(t.icon), label: t.label),
            ],
          ),
        ),
      );
}
