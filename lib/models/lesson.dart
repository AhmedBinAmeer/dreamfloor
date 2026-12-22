/// A multiple-choice question of a lesson's quiz.
class QuizQuestion {
  const QuizQuestion(this.question, this.options, this.answer);

  final String question;
  final List<String> options;
  final int answer; // position of the right option
}

/// One Totem lesson: a short explanation, a quiz and an article to read more.
class Lesson {
  const Lesson(this.title, this.summary, this.article, this.questions);

  final String title;
  final String summary;
  final String article; // web address opened in the WebView
  final List<QuizQuestion> questions;

  static const _wiki = 'https://en.wikipedia.org/wiki';

  static const all = [
    Lesson(
      'What is a candle?',
      'A candle shows one period of trading: the opening price, the highest, '
          'the lowest and the closing price. Teal means the price closed '
          'higher than it opened; coral means it closed lower.',
      '$_wiki/Candlestick_chart',
      [
        QuizQuestion('What does a teal candle mean?', [
          'The price closed higher than it opened',
          'The price closed lower than it opened',
          'Nobody traded',
        ], 0),
        QuizQuestion('Which value is NOT shown by one candle?', [
          'The highest price',
          "Tomorrow's price",
          'The opening price',
        ], 1),
        QuizQuestion('On a 1h chart, one candle covers...', [
          'one minute',
          'one hour',
          'one day',
        ], 1),
      ],
    ),
    Lesson(
      'Market vs limit orders',
      'A market order trades at once at the current price. A limit order '
          'waits until the price reaches the value you chose, so you control '
          'the price but it may never fill.',
      '$_wiki/Order_(exchange)',
      [
        QuizQuestion('Which order trades at once?', [
          'Limit order',
          'Market order',
          'Neither',
        ], 1),
        QuizQuestion('A limit buy waits for the price to...', [
          'fall to your limit',
          'rise to your limit',
          'stop moving',
        ], 0),
        QuizQuestion('The risk of a limit order is that it...', [
          'costs ten times more',
          'may never fill',
          'sells your other coins',
        ], 1),
      ],
    ),
    Lesson(
      'What is backtesting?',
      'Backtesting runs a set of trading rules over past prices to see what '
          'they would have earned. A good past result does not promise a good '
          'future one.',
      '$_wiki/Backtesting',
      [
        QuizQuestion('Backtesting runs trading rules over...', [
          'past prices',
          'future prices',
          'random prices',
        ], 0),
        QuizQuestion('A good backtest result...', [
          'promises future profit',
          'does not promise future profit',
          'removes all fees',
        ], 1),
        QuizQuestion('Buy and hold is useful as...', [
          'a baseline to compare with',
          'a way to avoid all losses',
          'a type of candle',
        ], 0),
      ],
    ),
    Lesson(
      'SMA (simple moving average)',
      'The average closing price of the last N candles. A crossover strategy '
          'buys when a fast average rises above a slow one and sells when it '
          'falls below.',
      '$_wiki/Moving_average',
      [
        QuizQuestion('An SMA of 20 is the average of the last 20...', [
          'closing prices',
          'trade sizes',
          'fees',
        ], 0),
        QuizQuestion('A crossover strategy buys when the fast average...', [
          'rises above the slow one',
          'falls below the slow one',
          'stops changing',
        ], 0),
        QuizQuestion('A longer average reacts to price changes...', [
          'faster',
          'more slowly',
          'exactly the same',
        ], 1),
      ],
    ),
    Lesson(
      'RSI (relative strength index)',
      'A number from 0 to 100 that compares recent gains with recent losses. '
          'Below 30 is often called oversold and above 70 overbought.',
      '$_wiki/Relative_strength_index',
      [
        QuizQuestion('RSI is always between...', [
          '0 and 100',
          '-1 and 1',
          '1 and 10',
        ], 0),
        QuizQuestion('An RSI below 30 is often called...', [
          'overbought',
          'oversold',
          'neutral',
        ], 1),
        QuizQuestion('RSI compares recent...', [
          'gains with losses',
          "buyers' names",
          'fees with balance',
        ], 0),
      ],
    ),
    Lesson(
      'Drawdown',
      'The largest fall from a high point to a later low. A 20% drawdown '
          'means the account was at some time 20% below its best value.',
      '$_wiki/Drawdown_(economics)',
      [
        QuizQuestion('Drawdown measures the fall from...', [
          'a high point to a later low',
          'the start to the end',
          'zero to the price',
        ], 0),
        QuizQuestion(
          '100 rises to 200, then falls to 150. The drawdown is...',
          ['50%', '25%', 'None, it is still up'],
          1,
        ),
        QuizQuestion('For the same return, a smaller drawdown is...', [
          'better',
          'worse',
          'impossible',
        ], 0),
      ],
    ),
  ];
}
