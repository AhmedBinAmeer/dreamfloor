import '../engine/trading_engine.dart';
import '../models/order.dart';
import '../models/position.dart';
import '../models/wallet.dart';
import '../services/database_helper.dart';
import 'cloud_sync.dart';

/// Loads and saves the user's portfolio.
class TradingRepository {
  TradingRepository(this._db, {this.cloud});

  final DatabaseHelper _db;
  final CloudSync? cloud; // null means keep the data on this phone only

  Future<Wallet> loadWallet() async => await _db.fetchWallet() ?? Wallet();

  /// Positions in a Map, so one coin's position is found by its symbol.
  Future<Map<String, Position>> loadPositions() async {
    return {for (final p in await _db.fetchPositions()) p.symbol: p};
  }

  Future<List<Order>> loadPendingOrders() async {
    final orders = await _db.fetchOrders();
    return orders.where((o) => o.status == OrderStatus.pending).toList();
  }

  /// Filled orders, newest first.
  Future<List<Order>> loadHistory() async {
    final orders = await _db.fetchOrders();
    return orders.where((o) => o.status == OrderStatus.filled).toList();
  }

  /// Also uploads the empty portfolio, so the cloud copy is reset too.
  Future<void> reset() async {
    await _db.resetPortfolio();
    await cloud?.portfolioChanged();
  }

  Future<void> saveTrade(TradeResult trade) async {
    await _db.saveTrade(
      trade.order,
      wallet: trade.wallet,
      position: trade.position,
    );
    await cloud?.portfolioChanged();
  }

  /// Saves a position's new stop-loss and take-profit.
  Future<void> saveTargets(Position position) async {
    await _db.updatePosition(position);
    await cloud?.portfolioChanged();
  }

  Future<void> cancelOrder(Order order) async {
    await _db.updateOrder(
      Order(
        id: order.id,
        symbol: order.symbol,
        side: order.side,
        type: order.type,
        quantity: order.quantity,
        price: order.price,
        createdAt: order.createdAt,
        status: OrderStatus.cancelled,
      ),
    );
  }
}
