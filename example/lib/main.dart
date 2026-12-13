import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:smart_navel/smart_navel.dart';

final SmartNavigator appNav = SmartNavigator(
  routes: {
    '/': (_, _) => SmartTabScaffold(
      tabs: [
        SmartTab(nav: labNav, root: '/lab', icon: Icons.science, label: 'Lab'),
        SmartTab(
          nav: otherNav,
          root: '/other',
          icon: Icons.tab,
          label: 'Other',
        ),
      ],
    ),
    '/full': (_, _) => const DemoPage('Full screen'),
  },
);
final SmartNavigator labNav = SmartNavigator(
  routes: {
    '/lab': (_, _) => const ChallengeLab(),
    '/a': (_, args) => const DemoPage('A'),
    '/b': (_, _) => const DemoPage('B'),
    '/c': (_, _) => const DemoPage('C'),
  },
);

final SmartNavigator otherNav = SmartNavigator(
  routes: {
    '/other': (_, _) => const DemoPage('Other tab'),
    '/c': (_, _) => const DemoPage('C'),
  },
);

void main() => runApp(SmartApp(nav: appNav));

class DemoPage extends StatelessWidget {
  const DemoPage(this.title, {super.key});
  final String title;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: Center(child: Text(title)),
  );
}

// Used by challenge 6.
class User {
  User(this.id);
  final int id;

  @override
  bool operator ==(Object other) => other is User && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

Future<void> settle() => Future<void>.delayed(const Duration(seconds: 1));

Future<void> open(
  String name, {
  Object? args,
  Duplicate duplicate = Duplicate.reuse,
}) async {
  labNav.to(name, args: args, duplicate: duplicate);
  await settle();
}

bool labIs(List<String> expected) => listEquals(labNav.stack, expected);

Future<void> reset() async {
  appNav.popToRoot();
  labNav.popToRoot();
  await settle();
}

typedef Challenge = (String title, Future<bool> Function() run);

final List<Challenge> challenges = [
  (
    '1. Double tap',
    () async {
      labNav.to('/a');
      labNav.to('/a');
      await settle();
      return labIs(['/lab', '/a']);
    },
  ),
  (
    '2. Two buttons at once',
    () async {
      labNav.to('/a');
      labNav.to('/b');
      await settle();
      return labIs(['/lab', '/a']);
    },
  ),
  (
    '3. Reuse an open screen',
    () async {
      await open('/a');
      await open('/b');
      await open('/a');
      return labIs(['/lab', '/a']);
    },
  ),
  (
    '4. Move to top',
    () async {
      await open('/a');
      await open('/b');
      await open('/a', duplicate: Duplicate.moveToTop);
      return labIs(['/lab', '/b', '/a']);
    },
  ),
  (
    '5. Different arguments',
    () async {
      await open('/a', args: 1);
      await open('/a', args: 2);
      return labIs(['/lab', '/a', '/a']);
    },
  ),
  (
    '6. Same object data',
    () async {
      await open('/a', args: User(7));
      await open('/a', args: User(7));
      return labIs(['/lab', '/a']);
    },
  ),
  (
    '7. Full screen from a tab',
    () async {
      await open('/full');
      return appNav.current == '/full' && labIs(['/lab']);
    },
  ),
  (
    '8. Screen owned by another tab',
    () async {
      await open('/c');
      return labNav.current == '/c';
    },
  ),
  (
    '9. Result comes back',
    () async {
      final result = labNav.to<String>('/a');
      await settle();
      await labNav.back('ok');
      return await result == 'ok';
    },
  ),
  (
    '10. Back on the last screen',
    () async {
      final popped = await labNav.back();
      return !popped && labIs(['/lab']);
    },
  ),
  (
    '11. offAll on the open root',
    () async {
      appNav.offAll('/');
      await settle();
      return listEquals(appNav.stack, ['/']);
    },
  ),
];

class ChallengeLab extends StatefulWidget {
  const ChallengeLab({super.key});

  @override
  State<ChallengeLab> createState() => _ChallengeLabState();
}

class _ChallengeLabState extends State<ChallengeLab> {
  final Map<String, (bool, String)> _results = {};
  bool _running = false;

  Future<void> _run(List<Challenge> list) async {
    if (_running) return;
    setState(() => _running = true);
    for (final (title, run) in list) {
      await reset();
      var passed = false;
      var detail = '';
      try {
        passed = await run();
        detail = 'lab: ${labNav.stack}\napp: ${appNav.stack}';
      } catch (e) {
        detail = '$e';
      }
      await reset();
      if (!mounted) return;
      setState(() => _results[title] = (passed, detail));
    }
    setState(() => _running = false);
  }

  @override
  Widget build(BuildContext context) {
    final passed = _results.values.where((r) => r.$1).length;
    return Scaffold(
      appBar: AppBar(title: Text('Challenge: $passed/${challenges.length}')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _running ? null : () => _run(challenges),
        label: Text(_running ? 'Running…' : 'Run all'),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 88),
        children: [
          for (final c in challenges)
            ListTile(
              title: Text(c.$1),
              subtitle: _results[c.$1] == null
                  ? null
                  : Text(_results[c.$1]!.$2),
              trailing: switch (_results[c.$1]?.$1) {
                true => const Icon(Icons.check_circle, color: Colors.green),
                false => const Icon(Icons.cancel, color: Colors.red),
                null => const Icon(Icons.play_arrow),
              },
              onTap: _running ? null : () => _run([c]),
            ),
        ],
      ),
    );
  }
}
