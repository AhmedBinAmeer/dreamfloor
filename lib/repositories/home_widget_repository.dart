import '../models/portfolio_summary.dart';
import '../services/home_widget_service.dart';
import '../views/widgets/formatters.dart';

/// Turns the portfolio into the lines of the home screen widget.
class HomeWidgetRepository {
  HomeWidgetRepository(this._service);

  final HomeWidgetService _service;

  Future<void> save(PortfolioSummary summary, DateTime now) {
    final time =
        '${now.hour.toString().padLeft(2, '0')}:'
        '${now.minute.toString().padLeft(2, '0')}';
    // Rounded first, so a tiny loss is not shown as a red "-0.00%".
    // Adding 0.0 turns "minus zero" into zero.
    final percent =
        double.parse(summary.profitPercent.toStringAsFixed(2)) + 0.0;
    return _service.show(
      value: '${formatMoney(summary.total)} USDT',
      change: '${formatPercent(percent)} since start, at $time',
      isUp: percent >= 0,
    );
  }

  /// Nobody is logged in: show no numbers.
  Future<void> clear() => _service.show(
    value: 'Dreamfloor',
    change: 'Log in to see your portfolio',
    isUp: true,
  );
}
