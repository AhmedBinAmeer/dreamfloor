import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app/routes.dart';
import 'app/theme.dart';
import 'repositories/market_repository.dart';
import 'services/api_client.dart';
import 'viewmodels/watchlist_view_model.dart';

void main() {
  runApp(DreamfloorApp(marketRepository: MarketRepository(ApiClient.instance)));
}

/// Root widget: sets up the theme and the named routes once for the whole app.
class DreamfloorApp extends StatelessWidget {
  const DreamfloorApp({super.key, required this.marketRepository});

  // Passed in so tests can use a fake one instead of the internet.
  final MarketRepository marketRepository;

  @override
  Widget build(BuildContext context) {
    // Providers sit above MaterialApp so every screen can reach them.
    return MultiProvider(
      providers: [
        Provider<MarketRepository>.value(value: marketRepository),
        // Created on first use and kept, so switching tabs does not refetch.
        ChangeNotifierProvider(
          create: (context) => WatchlistViewModel(context.read())..load(),
        ),
      ],
      child: MaterialApp(
        title: 'Dreamfloor',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        initialRoute: AppRoutes.splash, // the first screen shown
        routes: AppRoutes.routes,
      ),
    );
  }
}
