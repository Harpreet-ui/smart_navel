import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

typedef SmartPageBuilder = Widget Function(BuildContext context, Object? args);

/// What to do when the same screen (name + arguments) is already open.
enum Duplicate {
  /// Go back to the open screen (default).
  reuse,

  /// Remove the old copy and open a fresh one on top.
  moveToTop,

  /// Open another copy.
  allow,
}

/// Controls ONE Navigator. Use one for the app and one per nested navigator.
class SmartNavigator {
  SmartNavigator({required this.routes});

  final Map<String, SmartPageBuilder> routes;
  final GlobalKey<NavigatorState> key = GlobalKey<NavigatorState>();
  late final NavigatorObserver observer = _StackObserver(_stack);
  final List<Route<dynamic>> _stack = [];
  bool _navigationBusy = false;

  /// Set automatically for nested navigators.
  SmartNavigator? parent;

  NavigatorState get _state =>
      key.currentState ??
      (throw StateError('This SmartNavigator is not on screen yet.'));

  Iterable<Route<dynamic>> get _active => _stack.where((r) => r.isActive);

  /// Names of open routes, bottom to top. Dialogs without a name are null.
  List<String?> get stack => _active.map((r) => r.settings.name).toList();

  String? get current => _active.isEmpty ? null : _active.last.settings.name;

  /// True while a new screen is still animating in.
  bool get isBusy {
    final top = _active.isEmpty ? null : _active.last;
    return _navigationBusy ||
        (top is TransitionRoute &&
            top.animation?.status == AnimationStatus.forward);
  }

  /// Opens [name]. If this navigator doesn't have it, the parent handles it.
  /// Returns null without opening anything if busy or the screen is reused.
  Future<T?> to<T>(
    String name, {
    Object? args,
    Duplicate duplicate = Duplicate.reuse,
  }) async {
    final owner = _owner(name);
    if (owner != this) {
      return owner.to<T>(name, args: args, duplicate: duplicate);
    }
    if (isBusy) return null;

    final existing = _find(name, args);
    if (existing != null && duplicate != Duplicate.allow) {
      if (existing == _active.last) return null;
      if (duplicate == Duplicate.reuse) {
        _state.popUntil((r) => r == existing);
        return null;
      }
    }

    _navigationBusy = true;
    Future<void>.delayed(kThemeAnimationDuration, () {
      _navigationBusy = false;
    });
    final result = _state.push<dynamic>(_route(name, args));
    if (existing != null && duplicate == Duplicate.moveToTop) {
      _state.removeRoute(existing);
    }
    return await result as T?;
  }

  /// Replaces the top screen.
  Future<T?> replace<T>(String name, {Object? args}) async {
    final owner = _owner(name);
    if (owner != this) return owner.replace<T>(name, args: args);
    if (isBusy) return null;

    final existing = _find(name, args);
    if (existing != null) {
      _state.popUntil((r) => r == existing);
      return null;
    }
    return await _state.pushReplacement<dynamic, dynamic>(_route(name, args))
        as T?;
  }

  /// Clears this navigator and opens [name] (for example after login/logout).
  Future<T?> offAll<T>(String name, {Object? args}) async {
    final owner = _owner(name);
    if (owner != this) return owner.offAll<T>(name, args: args);

    // Already open as the first screen: go back to it instead of rebuilding.
    final existing = _find(name, args);
    if (existing != null && existing.isFirst) {
      _state.popUntil((r) => r == existing);
      return null;
    }

    return await _state.pushAndRemoveUntil<dynamic>(
        _route(name, args), (_) => false) as T?;
  }

  /// Safe back: never pops the last screen, and respects PopScope.
  Future<bool> back([Object? result]) => _state.maybePop(result);

  /// Goes back to [name]. Returns false (and does nothing) if it isn't open.
  bool backTo(String name) {
    if (!_active.any((r) => r.settings.name == name)) return false;
    _state.popUntil((r) => r.settings.name == name);
    return true;
  }

  void popToRoot() => key.currentState?.popUntil((r) => r.isFirst);

  Route<dynamic> onGenerateRoute(RouteSettings settings) =>
      _route(settings.name ?? '/', settings.arguments);

  /// Stops Flutter from splitting "/a/b" into several stacked screens.
  List<Route<dynamic>> initialRoutes(String name) => [_route(name, null)];

  SmartNavigator _owner(String name) =>
      routes.containsKey(name) || parent == null ? this : parent!._owner(name);

  Route<dynamic>? _find(String name, Object? args) {
    for (final r in _active.toList().reversed) {
      if (r.settings.name == name && _same(r.settings.arguments, args)) {
        return r;
      }
    }
    return null;
  }

  static bool _same(Object? a, Object? b) {
    if (a is Map && b is Map) return mapEquals(a, b);
    if (a is List && b is List) return listEquals(a, b);
    return a == b;
  }

  Route<dynamic> _route(String name, Object? args) {
    final builder = routes[name];
    return MaterialPageRoute<dynamic>(
      settings: RouteSettings(name: name, arguments: args),
      builder: (context) =>
          builder?.call(context, args) ??
          Scaffold(
            appBar: AppBar(),
            body: Center(child: Text('No screen for "$name"')),
          ),
    );
  }
}

class _StackObserver extends NavigatorObserver {
  _StackObserver(this.stack);
  final List<Route<dynamic>> stack;

  @override
  void didPush(Route route, Route? previousRoute) => stack.add(route);

  @override
  void didPop(Route route, Route? previousRoute) => stack.remove(route);

  @override
  void didRemove(Route route, Route? previousRoute) => stack.remove(route);

  @override
  void didReplace({Route? newRoute, Route? oldRoute}) {
    final i = oldRoute == null ? -1 : stack.indexOf(oldRoute);
    if (i >= 0 && newRoute != null) stack[i] = newRoute;
  }
}
