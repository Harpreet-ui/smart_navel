import 'package:flutter/material.dart';
import 'package:smart_navel/smart_navel.dart';

// Global: usable from services, blocs, interceptors (no BuildContext).
final SmartNavigator appNav = SmartNavigator(routes: {
  '/': (_, _) => SmartTabScaffold(tabs: [
        SmartTab(nav: homeNav, root: '/home', icon: Icons.home, label: 'Home'),
        SmartTab(
            nav: profileNav,
            root: '/profile',
            icon: Icons.person,
            label: 'Profile'),
      ]),
  '/login': (_, _) => const Page('Login'), // full screen, no bottom bar
});

final homeNav = SmartNavigator(routes: {
  '/home': (_, _) => const Page('Home', next: '/details'),
  '/details': (_, id) => Page('Details $id', next: '/login'),
});

final profileNav = SmartNavigator(routes: {
  '/profile': (_, _) => const Page('Profile', next: '/login'),
});

void main() => runApp(SmartApp(nav: appNav));

class Page extends StatelessWidget {
  const Page(this.title, {super.key, this.next});
  final String title;
  final String? next;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: Center(
          child: next == null
              ? Text(title)
              : FilledButton(
                  onPressed: () => context.nav.to(next!, args: 1),
                  child: Text('Open $next'),
                ),
        ),
      );
}
