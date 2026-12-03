<?php

/*
| Concurrency test worker — boots the real application in a separate PHP process and performs
| one sensitive operation at an agreed start time, so several workers hit MySQL simultaneously.
|
|   php worker.php <startAt> approve <orderId> <userId>
|   php worker.php <startAt> pos <userId> <productId> <quantity>
|   php worker.php <startAt> cancel <orderId> <userId>
|
| Prints one JSON line: {"ok":true} or {"ok":false,"code":"..."}.
*/

use App\Exceptions\BusinessException;
use App\Models\Order;
use App\Models\User;
use App\Services\OrderWorkflowService;
use App\Services\PosService;
use Illuminate\Contracts\Console\Kernel;

require __DIR__.'/../../vendor/autoload.php';
$app = require __DIR__.'/../../bootstrap/app.php';
$app->make(Kernel::class)->bootstrap();

[$startAt, $action] = [(float) $argv[1], $argv[2]];

// Barrier: every worker is fully booted and connected before the start signal.
DB::select('SELECT 1');
while (microtime(true) < $startAt) {
    usleep(200);
}

try {
    match ($action) {
        'approve' => app(OrderWorkflowService::class)->approve(Order::findOrFail($argv[3]), User::findOrFail($argv[4])),
        'cancel' => app(OrderWorkflowService::class)->cancel(Order::findOrFail($argv[3]), User::findOrFail($argv[4]), 'concurrency test'),
        'pos' => app(PosService::class)->checkout(User::with('role')->findOrFail($argv[3]), [
            'items' => [['product_id' => (int) $argv[4], 'quantity' => (int) $argv[5]]],
            'payment_method' => 'cash',
        ]),
    };
    echo json_encode(['ok' => true]);
} catch (BusinessException $e) {
    echo json_encode(['ok' => false, 'code' => $e->errorCode]);
} catch (Throwable $e) {
    echo json_encode(['ok' => false, 'code' => 'EXCEPTION', 'message' => get_class($e).': '.$e->getMessage()]);
}
