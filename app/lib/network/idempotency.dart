import 'package:uuid/uuid.dart';

import '../core/utils/canonical_json.dart';
import 'api_exception.dart';

/// Holds the Idempotency-Key of ONE logical submission (docs/API.md §2).
///
/// - A UUID v4 is generated for the first attempt.
/// - The same key is reused when the user retries the *same payload* after a
///   network failure / timeout / 5xx / IDEMPOTENCY_IN_PROGRESS.
/// - A new key is generated after success, after a definitive server
///   rejection (4xx), or as soon as the payload changes.
class IdempotencyKeyHolder {
  IdempotencyKeyHolder({String Function()? generator})
    : _generate = generator ?? (() => const Uuid().v4());

  final String Function() _generate;
  String? _key;
  String? _signature;

  String? get currentKey => _key;

  /// Returns the key to use for [payload] (reusing it when unchanged).
  String keyFor(Object? payload) {
    final signature = canonicalJson(payload);
    if (_key == null || signature != _signature) {
      _key = _generate();
      _signature = signature;
    }
    return _key!;
  }

  void markSuccess() => reset();

  void markFailure(Object error) {
    if (error is ApiException && error.shouldReuseIdempotencyKey) return;
    reset();
  }

  void reset() {
    _key = null;
    _signature = null;
  }

  /// Runs [action] with the right key and updates the holder state.
  Future<T> run<T>(
    Object? payload,
    Future<T> Function(String idempotencyKey) action,
  ) async {
    final key = keyFor(payload);
    try {
      final result = await action(key);
      markSuccess();
      return result;
    } catch (e) {
      markFailure(e);
      rethrow;
    }
  }
}

/// Keeps one [IdempotencyKeyHolder] per logical operation scope
/// (e.g. `order:55:approve`), so retries survive widget rebuilds.
class IdempotencyRegistry {
  IdempotencyRegistry({this.generator});

  /// Key generator (UUID v4 by default; injectable for tests).
  final String Function()? generator;
  final _holders = <String, IdempotencyKeyHolder>{};

  IdempotencyKeyHolder holder(String scope) =>
      _holders.putIfAbsent(scope, () => IdempotencyKeyHolder(generator: generator));

  void clear() => _holders.clear();
}
