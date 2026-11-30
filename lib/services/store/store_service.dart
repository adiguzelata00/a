import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tengri_taslari/data/store_products.dart';

import '../storage.dart';
import 'store_none.dart' if (dart.library.io) 'play_store_service.dart';

/// What happened to a purchase.
enum StoreEventKind { owned, pending, canceled, failed }

class StoreEvent {
  const StoreEvent(this.kind, this.productId);
  final StoreEventKind kind;
  final String productId;
}

/// App store billing (Google Play on Android). Products are one-time.
abstract class StoreService {
  /// Purchases and restores, as they are reported by the store.
  Stream<StoreEvent> get events;

  Future<bool> isAvailable();

  /// Localized prices ("₺49,99") of the products the store knows.
  Future<Map<String, String>> prices(Set<String> ids);

  /// Opens the store's purchase sheet. False if it could not be opened;
  /// the result arrives later through [events].
  Future<bool> buy(String productId);

  /// Asks the store again for what this account owns (through [events]).
  Future<void> restore();
}

/// No store (web, desktop, tests).
class NoStoreService implements StoreService {
  const NoStoreService();

  @override
  Stream<StoreEvent> get events => const Stream.empty();

  @override
  Future<bool> isAvailable() async => false;

  @override
  Future<Map<String, String>> prices(Set<String> ids) async => const {};

  @override
  Future<bool> buy(String productId) async => false;

  @override
  Future<void> restore() async {}
}

final storeServiceProvider = Provider<StoreService>(
  (ref) => createPlatformStore(),
);

class StoreState {
  const StoreState({
    this.owned = const {},
    this.prices = const {},
    this.available = false,
    this.pending = const {},
    this.lastEvent,
  });

  /// Owned product ids (kept on the device, so they work offline).
  final Set<String> owned;
  final Map<String, String> prices;
  final bool available;

  /// Purchases waiting for payment (e.g. cash at a shop).
  final Set<String> pending;

  /// Last purchase result, for a message on screen.
  final StoreEvent? lastEvent;

  Set<Perk> get perks => StoreProducts.perksOf(owned);

  StoreState copyWith({
    Set<String>? owned,
    Map<String, String>? prices,
    bool? available,
    Set<String>? pending,
    StoreEvent? lastEvent,
  }) => StoreState(
    owned: owned ?? this.owned,
    prices: prices ?? this.prices,
    available: available ?? this.available,
    pending: pending ?? this.pending,
    lastEvent: lastEvent ?? this.lastEvent,
  );
}

/// Owned products and prices; listens to the store.
class StoreController extends Notifier<StoreState> {
  static const key = 'purchases_v1';

  StreamSubscription<StoreEvent>? _sub;
  Future<void>? _init;

  @override
  StoreState build() {
    ref.onDispose(() => _sub?.cancel());
    final raw = ref.read(storageProvider).getString(key);
    var owned = <String>{};
    if (raw != null) {
      try {
        owned = {for (final id in jsonDecode(raw) as List) id as String};
      } catch (_) {}
    }
    return StoreState(owned: owned);
  }

  StoreService get _store => ref.read(storeServiceProvider);

  /// Connects to the store: prices and earlier purchases. Safe to repeat.
  Future<void> initialize() => _init ??= _connect();

  Future<void> _connect() async {
    _sub = _store.events.listen(_onEvent);
    try {
      if (!await _store.isAvailable()) return;
      final prices = await _store.prices(StoreProducts.ids);
      if (!ref.mounted) return;
      state = state.copyWith(available: true, prices: prices);
      await _store.restore();
    } catch (_) {
      // Offline or no store: owned items still work from the device.
    }
  }

  Future<bool> buy(String productId) async {
    await initialize();
    return _store.buy(productId);
  }

  Future<void> restore() async {
    await initialize();
    await _store.restore();
  }

  void _onEvent(StoreEvent e) {
    if (!ref.mounted) return;
    final pending = {...state.pending};
    var owned = state.owned;
    switch (e.kind) {
      case StoreEventKind.owned:
        pending.remove(e.productId);
        if (!owned.contains(e.productId)) {
          owned = {...owned, e.productId};
          ref
              .read(storageProvider)
              .setString(key, jsonEncode(owned.toList()..sort()));
        }
      case StoreEventKind.pending:
        pending.add(e.productId);
      case StoreEventKind.canceled:
      case StoreEventKind.failed:
        pending.remove(e.productId);
    }
    state = state.copyWith(owned: owned, pending: pending, lastEvent: e);
  }
}

final storeProvider = NotifierProvider<StoreController, StoreState>(
  StoreController.new,
);

/// What the owned products unlock.
final perksProvider = Provider<Set<Perk>>(
  (ref) => ref.watch(storeProvider.select((s) => s.perks)),
);
