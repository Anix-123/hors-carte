import 'package:material_ui/material_ui.dart';

import 'app_controller.dart';

/// Rend le contrôleur accessible à tout l'arbre de widgets.
class AppScope extends InheritedNotifier<AppController> {
  const AppScope({
    super.key,
    required AppController controller,
    required super.child,
  }) : super(notifier: controller);

  /// Accès avec abonnement : le widget se reconstruit quand l'état change.
  static AppController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope est absent de l’arbre de widgets.');
    return scope!.notifier!;
  }

  /// Accès sans abonnement, pour les rappels et les gestes.
  static AppController read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope est absent de l’arbre de widgets.');
    return scope!.notifier!;
  }
}
