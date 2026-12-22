import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../viewmodels/coin_search_view_model.dart';
import '../../viewmodels/favourites_view_model.dart';
import '../widgets/coin_icon.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_message.dart';
import '../widgets/formatters.dart';
import '../widgets/skeleton.dart';

/// Search every coin that trades against USDT. Tap one to open it, or the
/// star to keep it on The Dream.
class CoinSearchScreen extends StatelessWidget {
  const CoinSearchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final search = context.watch<CoinSearchViewModel>();
    final results = search.results;

    Widget body() {
      if (results.isNotEmpty) {
        // builder: only the rows on screen are created, so hundreds are fine.
        return ListView.builder(
          itemCount: results.length,
          itemBuilder: (context, index) => _row(context, results[index]),
        );
      }
      if (search.isLoading) {
        return const SingleChildScrollView(child: ListSkeleton());
      }
      return Center(
        child: SingleChildScrollView(
          child: search.error != null
              ? ErrorMessage(message: search.error!, onRetry: search.load)
              : const EmptyState(
                  icon: Icons.search_off,
                  message: 'No coin matches that.',
                ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Search coins')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                key: const Key('search'),
                autocorrect: false,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  labelText: 'Coin name, e.g. DOGE',
                  border: OutlineInputBorder(),
                ),
                onChanged: search.search,
              ),
            ),
            Expanded(child: body()),
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, String symbol) {
    final favourites = context.watch<FavouritesViewModel>();
    final isFavourite = favourites.isFavourite(symbol);
    return ListTile(
      leading: CoinIcon(symbol: symbol, size: 32),
      title: Text(coinName(symbol)),
      subtitle: const Text('USDT'),
      trailing: IconButton(
        tooltip:
            '${isFavourite ? 'Remove' : 'Add'} ${coinName(symbol)} '
            '${isFavourite ? 'from' : 'to'} favourites',
        icon: Icon(isFavourite ? Icons.star : Icons.star_border),
        color: isFavourite ? context.colors.secondary : null,
        onPressed: () => favourites.toggle(symbol),
      ),
      onTap: () => Navigator.pushNamed(
        context,
        AppRoutes.priceDetail,
        arguments: symbol,
      ),
    );
  }
}
