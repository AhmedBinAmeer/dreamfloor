/// One Totem lesson: a short explanation and an article to read more.
class Lesson {
  const Lesson(this.title, this.summary, this.article);

  final String title;
  final String summary;
  final String article; // web address opened in the WebView

  static const _wiki = 'https://en.wikipedia.org/wiki';

  static const all = [
    Lesson(
      'What is a candle?',
      'A candle shows one period of trading: the opening price, the highest, '
          'the lowest and the closing price. Teal means the price closed '
          'higher than it opened; coral means it closed lower.',
      '$_wiki/Candlestick_chart',
    ),
    Lesson(
      'Market vs limit orders',
      'A market order trades at once at the current price. A limit order '
          'waits until the price reaches the value you chose, so you control '
          'the price but it may never fill.',
      '$_wiki/Order_(exchange)',
    ),
    Lesson(
      'What is backtesting?',
      'Backtesting runs a set of trading rules over past prices to see what '
          'they would have earned. A good past result does not promise a good '
          'future one.',
      '$_wiki/Backtesting',
    ),
    Lesson(
      'SMA (simple moving average)',
      'The average closing price of the last N candles. A crossover strategy '
          'buys when a fast average rises above a slow one and sells when it '
          'falls below.',
      '$_wiki/Moving_average',
    ),
    Lesson(
      'RSI (relative strength index)',
      'A number from 0 to 100 that compares recent gains with recent losses. '
          'Below 30 is often called oversold and above 70 overbought.',
      '$_wiki/Relative_strength_index',
    ),
    Lesson(
      'Drawdown',
      'The largest fall from a high point to a later low. A 20% drawdown '
          'means the account was at some time 20% below its best value.',
      '$_wiki/Drawdown_(economics)',
    ),
  ];
}
