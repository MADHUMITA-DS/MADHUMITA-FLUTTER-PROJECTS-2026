import 'package:flutter/widgets.dart';

import 'local_data_service.dart';

/// Makes the single [LocalDataService] instance available to every screen.
///
/// Use [AppScope.watch] when the screen has to redraw itself when the data
/// changes, and [AppScope.read] when it only needs to trigger an action.
class AppScope extends InheritedNotifier<LocalDataService> {
  const AppScope({
    super.key,
    required LocalDataService service,
    required super.child,
  }) : super(notifier: service);

  /// Subscribes the calling widget to data changes.
  static LocalDataService watch(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope is missing above this widget');
    return scope!.notifier!;
  }

  /// Reads the service without listening to changes.
  static LocalDataService read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope is missing above this widget');
    return scope!.notifier!;
  }
}
