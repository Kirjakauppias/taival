import 'package:flutter/widgets.dart';

import 'controllers/auth_controller.dart';

/// Välittää AuthControllerin sovelluksen widget-puuhun.
///
/// InheritedNotifier ilmoittaa AuthControllerin muutoksista
/// niille widgeteille, jotka kuuntelevat sitä.
class AuthSessionScope extends InheritedNotifier<AuthController> {
  const AuthSessionScope({
    super.key,
    required AuthController controller,
    required super.child,
  }) : super(notifier: controller);

  /// Hakee AuthControllerin nykyisestä widget-puusta.
  ///
  /// Rekisteröi samalla riippuvuuden, jolloin widget
  /// voidaan rakentaa uudelleen istunnon muuttuessa.
  static AuthController of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<AuthSessionScope>();

    assert(scope != null, 'AuthSessionScope puuttuu widget-puusta.');

    return scope!.notifier!;
  }
}
