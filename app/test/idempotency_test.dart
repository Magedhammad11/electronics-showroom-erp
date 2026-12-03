import 'package:almas/network/api_exception.dart';
import 'package:almas/network/idempotency.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late int counter;
  late IdempotencyKeyHolder holder;
  const network = ApiException(code: ApiErrorCode.network, message: '');

  setUp(() {
    counter = 0;
    holder = IdempotencyKeyHolder(generator: () => 'key-${++counter}');
  });

  Future<String> attempt(Object payload, {Object? error}) async {
    String? used;
    try {
      await holder.run(payload, (key) async {
        used = key;
        if (error != null) throw error;
        return true;
      });
    } catch (_) {}
    return used!;
  }

  test('default generator produces UUID v4', () {
    final key = IdempotencyKeyHolder().keyFor({'a': 1});
    expect(
      RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$').hasMatch(key),
      isTrue,
    );
  });

  test('retry of the same payload after a network failure reuses the key', () async {
    final first = await attempt({'items': [1, 2]}, error: network);
    final second = await attempt({'items': [1, 2]});
    expect(first, 'key-1');
    expect(second, 'key-1');
  });

  test('map key order does not matter', () async {
    await attempt({'a': 1, 'b': 2}, error: network);
    expect(await attempt({'b': 2, 'a': 1}), 'key-1');
  });

  test('new key after success', () async {
    expect(await attempt({'x': 1}), 'key-1');
    expect(await attempt({'x': 1}), 'key-2');
  });

  test('new key when the user edits the payload', () async {
    await attempt({'qty': 1}, error: network);
    expect(await attempt({'qty': 2}), 'key-2');
  });

  test('timeouts / 5xx / in-progress keep the key; 4xx resets it', () async {
    await attempt({'p': 1}, error: const ApiException(code: ApiErrorCode.timeout, message: ''));
    expect(holder.currentKey, 'key-1');
    await attempt({'p': 1}, error: const ApiException(code: ApiErrorCode.serverError, message: '', statusCode: 503));
    expect(holder.currentKey, 'key-1');
    await attempt({'p': 1}, error: const ApiException(code: ApiErrorCode.idempotencyInProgress, message: '', statusCode: 409));
    expect(holder.currentKey, 'key-1');
    await attempt({'p': 1}, error: const ApiException(code: ApiErrorCode.insufficientStock, message: '', statusCode: 409));
    expect(holder.currentKey, isNull);
    expect(await attempt({'p': 1}), 'key-2');
  });

  test('registry keeps one holder per scope and clears on logout', () {
    final registry = IdempotencyRegistry(generator: () => 'k');
    expect(identical(registry.holder('order:1:approve'), registry.holder('order:1:approve')), isTrue);
    expect(identical(registry.holder('order:1:approve'), registry.holder('order:2:approve')), isFalse);
    final before = registry.holder('pos:checkout');
    registry.clear();
    expect(identical(before, registry.holder('pos:checkout')), isFalse);
  });
}
