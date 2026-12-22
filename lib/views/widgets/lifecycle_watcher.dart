import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../viewmodels/alert_view_model.dart';
import '../../viewmodels/live_price_view_model.dart';
import '../../viewmodels/lock_view_model.dart';

/// Stops the live prices in the background and restarts them on return.
///
/// Link to the Android activity lifecycle (Flutter reports it through
/// didChangeAppLifecycleState):
///   resumed         = onResume(): visible and in use
///   inactive        = onPause(): visible but not focused, e.g. a dialog
///   hidden, paused  = onStop(): not visible any more
///   detached        = onDestroy()
class LifecycleWatcher extends StatefulWidget {
  const LifecycleWatcher({super.key, required this.child});

  final Widget child;

  @override
  State<LifecycleWatcher> createState() => _LifecycleWatcherState();
}

class _LifecycleWatcherState extends State<LifecycleWatcher>
    with WidgetsBindingObserver {
  late final LivePriceViewModel _prices;
  late final LockViewModel _lock;

  @override
  void initState() {
    super.initState();
    _prices = context.read<LivePriceViewModel>(); // also starts the socket
    _lock = context.read<LockViewModel>();
    WidgetsBinding.instance.addObserver(this); // start receiving changes
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<AlertViewModel>().reload(); // fired in the background?
      _prices.resume();
      _lock.onForeground(); // locks if we were away long enough
    } else if (state != AppLifecycleState.inactive) {
      _prices.pause(); // hidden, paused or detached
      _lock.onBackground();
    }
  }

  /// The Back button must not move around behind the lock screen. Returning
  /// true means "handled", so nothing else happens.
  @override
  Future<bool> didPopRoute() async => _lock.isLocked;

  @override
  Widget build(BuildContext context) => widget.child;
}
