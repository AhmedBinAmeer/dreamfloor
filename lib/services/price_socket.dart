import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart' show setEquals;
import 'package:web_socket_channel/web_socket_channel.dart';

import '../models/ticker.dart';

/// An open connection: the messages arriving, and a way to close it.
/// Tests supply their own, so they need no internet.
class SocketConnection {
  SocketConnection(this.messages, this.close);

  final Stream<dynamic> messages;
  final void Function() close;
}

SocketConnection _openWebSocket(Uri uri) {
  final channel = WebSocketChannel.connect(uri);
  // A failed connection is also reported on the stream, which we listen to.
  channel.ready.catchError((_) {});
  return SocketConnection(channel.stream, () => channel.sink.close());
}

/// Live prices from Binance over one WebSocket, offered as Dart Streams.
/// Unlike a REST request, the server keeps sending until we close.
class PriceSocket {
  PriceSocket(this.symbols, {SocketConnection Function(Uri)? open})
    : _openConnection = open ?? _openWebSocket;

  Set<String> symbols; // changes as the user holds or looks at other coins
  final SocketConnection Function(Uri) _openConnection;

  // broadcast: more than one listener is allowed.
  final _prices = StreamController<Ticker>.broadcast();
  final _status = StreamController<bool>.broadcast();

  Stream<Ticker> get prices => _prices.stream;

  /// true when data is arriving, false when the connection is lost.
  Stream<bool> get connectionChanges => _status.stream;

  SocketConnection? _connection;
  StreamSubscription<dynamic>? _subscription;
  Timer? _retryTimer;
  Timer? _silenceTimer;
  bool _wanted = false; // false after disconnect(), so we do not retry
  int _failures = 0;

  /// One "combined stream" address carries all the symbols.
  Uri get uri {
    final streams = symbols.map((s) => '${s.toLowerCase()}@ticker').join('/');
    return Uri.parse('wss://stream.binance.com:9443/stream?streams=$streams');
  }

  /// Exponential backoff: wait 1, 2, 4, 8, 16, then 30 seconds.
  static Duration backoff(int failures) =>
      Duration(seconds: min(1 << min(failures, 5), 30));

  void connect() {
    if (_wanted) return; // already connected or trying
    _wanted = true;
    _failures = 0;
    _open();
  }

  void disconnect() {
    _wanted = false;
    _retryTimer?.cancel();
    _close();
  }

  /// Changes which coins are streamed, reconnecting if the set is different.
  void watch(Set<String> next) {
    if (setEquals(next, symbols)) return;
    symbols = next;
    if (!_wanted) return;
    _retryTimer?.cancel();
    // A planned swap, so listeners are not told the line was lost.
    _close(notify: false);
    _open();
  }

  void _open() {
    final connection = _openConnection(uri);
    _connection = connection;
    _subscription = connection.messages.listen(
      _onMessage,
      onError: (_) => _drop(),
      onDone: _drop, // the server closed the connection
    );
    _expectMessage();
  }

  // Binance sends every second, so a long silence means the line is dead
  // even if nothing reported an error.
  void _expectMessage() {
    _silenceTimer?.cancel();
    _silenceTimer = Timer(const Duration(seconds: 15), _drop);
  }

  void _onMessage(dynamic message) {
    final Ticker ticker;
    try {
      final json = jsonDecode(message as String) as Map<String, dynamic>;
      ticker = Ticker.fromStreamJson(json['data'] as Map<String, dynamic>);
    } catch (_) {
      return; // ignore anything that is not a price update
    }
    _failures = 0; // it works, so the next retry starts at 1 second again
    _expectMessage();
    _status.add(true);
    _prices.add(ticker);
  }

  /// The connection was lost: close it and try again after a wait.
  void _drop() {
    _close();
    if (!_wanted) return;
    _retryTimer?.cancel();
    _retryTimer = Timer(backoff(_failures++), _open);
  }

  void _close({bool notify = true}) {
    _silenceTimer?.cancel();
    _subscription?.cancel();
    _subscription = null;
    _connection?.close();
    _connection = null;
    if (notify) _status.add(false);
  }
}
