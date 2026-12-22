import 'package:dreamfloor/repositories/lock_repository.dart';
import 'package:dreamfloor/viewmodels/auth_view_model.dart';
import 'package:dreamfloor/viewmodels/lock_view_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_market_repository.dart';

void main() {
  test('the PIN is stored only as a salted hash', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final lock = LockRepository(prefs);
    await lock.savePin('u1', '1234');

    for (final key in prefs.getKeys()) {
      expect(prefs.get(key).toString(), isNot(contains('1234')));
    }
    expect(await lock.checkPin('u1', '0000'), 4);
    expect(await lock.checkPin('u1', '1234'), isNull);
    await lock.remove('u1');
    expect(lock.hasPin('u1'), isFalse);
  });

  test('the app locks only after 30 seconds away', () async {
    final auth = AuthViewModel(
      FakeAccountRepository(),
      restoreData: (change) => change(),
    );
    await auth.start();
    var time = DateTime(2026);
    final repository = FakeLockRepository()..pins['u1'] = '1234';
    final lock = LockViewModel(
      repository,
      FakeBiometricService(),
      auth,
      now: () => time,
    );
    await lock.unlockWithPin('1234'); // locked at launch

    lock.onBackground();
    time = time.add(const Duration(seconds: 29));
    lock.onForeground();
    expect(lock.isLocked, isFalse);

    lock.onBackground();
    time = time.add(const Duration(seconds: 30));
    lock.onForeground();
    expect(lock.isLocked, isTrue);
  });

  test('five wrong PINs sign the user out', () async {
    final auth = AuthViewModel(
      FakeAccountRepository(),
      restoreData: (change) => change(),
    );
    await auth.start();
    final repository = FakeLockRepository()..pins['u1'] = '1234';
    final lock = LockViewModel(repository, FakeBiometricService(), auth);

    for (var i = 0; i < LockRepository.maxTries; i++) {
      await lock.unlockWithPin('0000');
    }
    expect(auth.user, isNull);
    expect(lock.isLocked, isFalse);
    expect(repository.pins, isEmpty);
  });
}
