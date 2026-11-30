import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tengri_taslari/core/core.dart';
import 'package:tengri_taslari/data/cosmetics.dart';
import 'package:tengri_taslari/data/run_setup.dart';
import 'package:tengri_taslari/data/store_products.dart';
import 'package:tengri_taslari/services/settings_service.dart';
import 'package:tengri_taslari/services/storage.dart';
import 'package:tengri_taslari/services/store/store_service.dart';
import 'package:tengri_taslari/ui/game/cosmetics_providers.dart';
import 'package:tengri_taslari/ui/game/game_state.dart';

import 'game_flow_test.dart' show Harness;
import 'leaderboard_test.dart' show pumpApp;

/// A store where every purchase succeeds at once.
class FakeStore implements StoreService {
  FakeStore({Set<String>? alreadyOwned}) : owned = {...?alreadyOwned};

  final Set<String> owned;
  final _events = StreamController<StoreEvent>.broadcast();
  final List<String> bought = [];

  @override
  Stream<StoreEvent> get events => _events.stream;

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<Map<String, String>> prices(Set<String> ids) async => {
    for (final id in ids) id: '₺49,99',
  };

  @override
  Future<bool> buy(String productId) async {
    bought.add(productId);
    owned.add(productId);
    scheduleMicrotask(
      () => _events.add(StoreEvent(StoreEventKind.owned, productId)),
    );
    return true;
  }

  @override
  Future<void> restore() async {
    for (final id in owned) {
      scheduleMicrotask(
        () => _events.add(StoreEvent(StoreEventKind.owned, id)),
      );
    }
  }
}

Future<void> frames(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 300));
  }
}

Future<void> tap(WidgetTester tester, String key) async {
  final f = find.byKey(Key(key));
  if (f.evaluate().isEmpty) {
    // Lazy lists build only what is on screen.
    await tester.scrollUntilVisible(
      f,
      200,
      scrollable: find.byType(Scrollable).last,
    );
  }
  await tester.ensureVisible(f);
  await tester.pump();
  await tester.tap(find.byKey(Key(key)));
  await frames(tester);
}

/// Closes the top screen (store / settings).
Future<void> back(WidgetTester tester) async {
  Navigator.of(tester.element(find.byType(Scaffold).last)).pop();
  await frames(tester);
}

/// Main menu (it animates forever, so no pumpAndSettle).
Future<Harness> openMenu(WidgetTester tester, Harness h) async {
  await pumpApp(tester, h);
  return h;
}

void main() {
  test('products unlock their perks; the full version unlocks all', () {
    expect(StoreProducts.perksOf(['remove_ads']), {
      Perk.noAds,
      Perk.supporterGift,
    });
    expect(StoreProducts.perksOf(['full_version']), Perk.values.toSet());
    expect(StoreProducts.perksOf(['unknown']), isEmpty);
  });

  test('a locked skin falls back to the free one', () {
    expect(Cosmetics.activeTileSkin('jade', {}).id, 'classic');
    expect(Cosmetics.activeTileSkin('jade', {Perk.cosmetics}).id, 'jade');
    expect(Cosmetics.activeRackSkin('crimson', {Perk.cosmetics}).id, 'walnut');
    expect(
      Cosmetics.activeRackSkin('crimson', {Perk.supporterGift}).id,
      'crimson',
    );
  });

  test('a Kara Gök run has higher targets, less money and is saved', () {
    final normal = newRun('HARDSEED');
    final hard = newRun('HARDSEED', hard: true);
    expect(hard.hard, isTrue);
    expect(hard.money, lessThan(normal.money));
    expect(hard.currentTarget, greaterThan(normal.currentTarget));

    final restored = RunState.fromJson(
      hard.toJson(),
      rules: defaultRunRules,
      hardRules: hardRunRules,
      catalog: defaultCatalog,
    );
    expect(restored.hard, isTrue);
    expect(restored.currentTarget, hard.currentTarget);
    expect(
      () => RunState.fromJson(
        hard.toJson(),
        rules: defaultRunRules,
        catalog: defaultCatalog,
      ),
      throwsFormatException,
    );
  });

  testWidgets('buying "Reklamsız" stops boss ads and unlocks the gift', (
    tester,
  ) async {
    final store = FakeStore();
    final h = await openMenu(
      tester,
      Harness(seed: null, target: 1, billing: store),
    );
    await tap(tester, 'menu-store');
    expect(find.byKey(const Key('store-screen')), findsOneWidget);
    await tap(tester, 'buy-remove_ads');
    expect(store.bought, ['remove_ads']);
    expect(find.text('Teşekkürler! Satın alma tamamlandı.'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('product-remove_ads')),
        matching: find.text('Sahipsin'),
      ),
      findsOneWidget,
    );
    final perks = h.container.read(perksProvider);
    expect(perks, contains(Perk.noAds));

    // The gift rack can be chosen now.
    h.container
        .read(settingsProvider.notifier)
        .update((s) => s.copyWith(rackSkin: 'crimson'));
    expect(h.container.read(activeRackSkinProvider).id, 'crimson');

    // A full floor: no ad after the boss.
    await back(tester);
    h.controller.newRun();
    await frames(tester);
    for (var trial = 0; trial < 3; trial++) {
      await h.startRound(tester);
      await h.playOut(tester);
      await h.tap(tester, 'collect');
      await h.tap(tester, 'leave-shop');
    }
    expect(h.run.floor, 2);
    expect(h.ads.shown, isEmpty);
  });

  testWidgets('Kara Gök is locked until bought, then starts a hard run', (
    tester,
  ) async {
    final store = FakeStore();
    final h = await openMenu(tester, Harness(seed: null, billing: store));
    await tap(tester, 'menu-hard');
    expect(find.byKey(const Key('store-screen')), findsOneWidget);
    expect(h.state.run, isNull);

    await tap(tester, 'buy-hard_mode');
    await back(tester);
    await tap(tester, 'menu-hard');
    expect(h.state.screen, GameScreen.roundSelect);
    expect(h.run.hard, isTrue);
    expect(find.textContaining('KARA GÖK'), findsWidgets);
  });

  testWidgets('owned products are kept on the device and restored', (
    tester,
  ) async {
    final store = MemoryStore();
    final first = Harness(seed: null, billing: FakeStore(), store: store);
    await openMenu(tester, first);
    await tap(tester, 'menu-store');
    await tap(tester, 'buy-cosmetics_pack');
    expect(store.getString(StoreController.key), contains('cosmetics_pack'));

    // Next start, offline (no store): the pack is still unlocked.
    final second = Harness(seed: null, store: store);
    expect(second.container.read(perksProvider), contains(Perk.cosmetics));
  });

  testWidgets('a locked skin opens the store; an unlocked one is chosen', (
    tester,
  ) async {
    final h = await openMenu(
      tester,
      Harness(seed: null, billing: FakeStore(alreadyOwned: {'cosmetics_pack'})),
    );
    await tap(tester, 'menu-settings');
    await tap(tester, 'skin-crimson'); // gift of "Reklamsız": locked
    expect(find.byKey(const Key('store-screen')), findsOneWidget);
    // Opening the store restored the earlier purchase.
    expect(h.container.read(perksProvider), contains(Perk.cosmetics));
    await back(tester);
    await tap(tester, 'skin-jade');
    expect(h.container.read(settingsProvider).tileSkin, 'jade');
    expect(h.container.read(activeTileSkinProvider).id, 'jade');
  });
}
