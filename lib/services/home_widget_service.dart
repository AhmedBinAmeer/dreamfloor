import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

/// Sends text to the Android home screen widget. The widget itself is drawn by
/// PortfolioWidgetProvider.kt from what is saved here.
class HomeWidgetService {
  Future<void> show({
    required String value,
    required String change,
    required bool isUp,
  }) async {
    try {
      await HomeWidget.saveWidgetData('value', value);
      await HomeWidget.saveWidgetData('change', change);
      await HomeWidget.saveWidgetData('isUp', isUp);
      await HomeWidget.updateWidget(androidName: 'PortfolioWidgetProvider');
    } catch (e) {
      // A missing widget must never stop the app.
      debugPrint('Home widget not updated: $e');
    }
  }
}
