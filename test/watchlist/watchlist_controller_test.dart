import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/config/app_config.dart';
import 'package:trading_app/core/persistence/key_value_store.dart';
import 'package:trading_app/core/result.dart';
import 'package:trading_app/features/watchlist/application/watchlist_controller.dart';
import 'package:trading_app/features/watchlist/data/watchlist_repository.dart';
import 'package:trading_app/features/watchlist/domain/watchlist.dart';

import '../support/fakes.dart';

void main() {
  late InMemoryStore storage;
  var tick = 0;

  WatchlistController newController([KeyValueStore? store]) => WatchlistController(
        repository: WatchlistRepository(store ?? storage),
        clock: () => DateTime.fromMicrosecondsSinceEpoch(++tick),
      );

  Future<Watchlist> createList(WatchlistController c, String name) async =>
      (await c.create(name) as Ok<Watchlist>).value;

  setUp(() => storage = InMemoryStore());

  test('first launch seeds default watchlists', () {
    final controller = newController();
    expect(controller.watchlists.map((w) => w.name), ['Watchlist 1', 'Banks']);
    expect(controller.selected!.name, 'Watchlist 1');
  });

  test('create, rename and delete', () async {
    final controller = newController();
    final list = await createList(controller, '  Tech  ');
    expect(list.name, 'Tech');
    expect(controller.selected!.id, list.id);

    expect((await controller.rename(list.id, 'IT')).isOk, isTrue);
    expect(controller.byId(list.id)!.name, 'IT');

    expect((await controller.delete(list.id)).isOk, isTrue);
    expect(controller.byId(list.id), isNull);
    expect(controller.selected, isNotNull, reason: 'selection falls back to a neighbour');
  });

  test('rejects empty, too long and duplicate names', () async {
    final controller = newController();
    expect((await controller.create('   ')).errorOrNull, contains('empty'));
    expect((await controller.create('x' * (AppConfig.maxWatchlistNameLength + 1))).errorOrNull,
        contains('under'));
    expect((await controller.create('banks')).errorOrNull, contains('already exists'));

    final banks = controller.watchlists.last;
    expect((await controller.rename(banks.id, 'Banks')).isOk, isTrue, reason: 'own name is fine');
  });

  test('caps the number of watchlists', () async {
    final controller = newController();
    while (controller.canCreate) {
      await controller.create('List ${controller.watchlists.length}');
    }
    expect((await controller.create('One more')).errorOrNull, contains('up to'));
  });

  test('picker keeps existing order and appends new stocks', () async {
    final controller = newController();
    final id = controller.selected!.id; // RELIANCE, TCS, INFY, HDFCBANK, ICICIBANK
    await controller.move(id, 0, 4);
    await controller.setSymbols(id, {'TCS', 'ICICIBANK', 'RELIANCE', 'ITC', 'SBIN'});
    expect(controller.byId(id)!.symbols, ['TCS', 'ICICIBANK', 'RELIANCE', 'SBIN', 'ITC']);
  });

  test('reorder, remove and undo', () async {
    final controller = newController();
    final id = controller.selected!.id;
    await controller.move(id, 4, 0);
    expect(controller.byId(id)!.symbols, ['ICICIBANK', 'RELIANCE', 'TCS', 'INFY', 'HDFCBANK']);

    await controller.removeSymbol(id, 'TCS');
    expect(controller.byId(id)!.symbols, isNot(contains('TCS')));

    await controller.insertSymbol(id, 'TCS', 2);
    expect(controller.byId(id)!.symbols, ['ICICIBANK', 'RELIANCE', 'TCS', 'INFY', 'HDFCBANK']);
  });

  test('everything is restored after a restart', () async {
    final controller = newController();
    final list = await createList(controller, 'Swing');
    await controller.setSymbols(list.id, {'LT', 'ITC', 'SBIN'});
    await controller.move(list.id, 2, 0);
    await controller.removeSymbol(controller.watchlists.first.id, 'INFY');

    final restored = newController();
    expect(restored.watchlists.map((w) => w.name), ['Watchlist 1', 'Banks', 'Swing']);
    expect(restored.byId(list.id)!.symbols, ['LT', 'SBIN', 'ITC']);
    expect(restored.watchlists.first.symbols, isNot(contains('INFY')));
    expect(restored.selected!.id, list.id);
  });

  test('an emptied set of watchlists stays empty after restart', () async {
    final controller = newController();
    for (final w in controller.watchlists) {
      await controller.delete(w.id);
    }
    expect(newController().watchlists, isEmpty);
    expect(newController().selected, isNull);
  });

  test('bad saved data is sanitized or replaced by defaults', () {
    final dirty = InMemoryStore({
      WatchlistRepository.storageKey:
          '{"watchlists":[{"id":"a","name":"A","symbols":["TCS","FAKE","TCS","SBIN"]}],"selectedId":"gone"}',
    });
    final controller = newController(dirty);
    expect(controller.watchlists.single.symbols, ['TCS', 'SBIN']);
    expect(controller.selected!.id, 'a');

    final broken = InMemoryStore({WatchlistRepository.storageKey: '{"watchlists": 3}'});
    expect(newController(broken).watchlists.map((w) => w.name), ['Watchlist 1', 'Banks']);
  });

  test('save failures are reported but the change is kept in memory', () async {
    final controller = newController(FailingStore());
    final id = controller.selected!.id;
    final result = await controller.removeSymbol(id, 'TCS');
    expect(result.errorOrNull, contains("Couldn't save"));
    expect(controller.byId(id)!.symbols, isNot(contains('TCS')));
  });
}
