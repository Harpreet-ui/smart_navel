# smart_navel
![image alt](https://github.com/Harpreet-ui/smart_navel/blob/d739dd527736650bcd797d9114fe12773fc690da/GitHub%20thumbnail%401x.png)
## Install
```yaml
dependencies:
  smart_navel: ^0.1.0
```

## Use
```dart
import 'package:smart_navel/smart_navel.dart';

final appNav = SmartNavigator(routes: {
  '/': (_, __) => const HomeScreen(),
  '/details': (_, args) => DetailsScreen(id: args as int),
});
void main() => runApp(SmartApp(nav: appNav));
```

| Call | Effect |
|---|---|
| `context.nav.to('/details', args: 5)` | open (nearest navigator, else parent) |
| `appNav.to('/login')` | full screen, no context needed |
| `.replace(name)` | replace top screen |
| `.offAll(name)` | clear stack and open |
| `.back(result)` / `.backTo(name)` / `.popToRoot()` | go back |

`to(..., duplicate: Duplicate.reuse | moveToTop | allow)`

Bottom tabs: see `example/main.dart`.

## Rules
- Create each SmartNavigator once (top level or in a service), never inside `build`.
- One SmartNavigator per Navigator; do not place the same one on screen twice.
- A tab navigator works only after its tab has been opened.
- `reuse` and `backTo` close the screens above without asking PopScope.
- Not covered: web URL sync and browser history.
