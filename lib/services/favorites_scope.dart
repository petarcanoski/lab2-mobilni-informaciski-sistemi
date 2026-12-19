import 'package:material_ui/material_ui.dart';

import 'favorites_service.dart';

/// Makes the [FavoritesService] available to every screen and widget below it,
/// and rebuilds the widgets that use it whenever the favorites change.
class FavoritesScope extends InheritedNotifier<FavoritesService> {
  const FavoritesScope({
    super.key,
    required FavoritesService favorites,
    required super.child,
  }) : super(notifier: favorites);

  static FavoritesService of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<FavoritesScope>();
    assert(scope != null, 'No FavoritesScope found above this widget.');
    return scope!.notifier!;
  }
}
