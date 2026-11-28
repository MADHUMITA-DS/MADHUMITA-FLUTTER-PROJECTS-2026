import 'package:flutter/material.dart';

/// Global navigator used to route from notification taps (which fire without
/// a BuildContext) to the relevant screen.
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();