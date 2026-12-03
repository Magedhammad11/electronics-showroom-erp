<?php

namespace App\Http\Controllers\Api\V1;

use App\Enums\OrderStatus;
use App\Enums\PaymentMethod;
use App\Http\Controllers\Controller;
use App\Http\Requests\AssignDeliveryRequest;
use App\Http\Requests\ConfirmDeliveryRequest;
use App\Http\Requests\DeliveryStatusRequest;
use App\Http\Requests\PaymentMethodRequest;
use App\Http\Requests\ReasonRequest;
use App\Http\Resources\InvoiceResource;
use App\Http\Resources\OrderResource;
use App\Models\Order;
use App\Models\User;
use App\Services\InvoiceService;
use App\Services\OrderWorkflowService;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Gate;

/**
 * Workflow endpoints. Route middleware checks the permission; the service enforces the state
 * machine, stock rules and (for delivery steps) that the caller is the assigned representative.
 */
class OrderWorkflowController extends Controller
{
    public function __construct(
        private readonly OrderWorkflowService $workflow,
        private readonly InvoiceService $invoices,
    ) {}

    public function approve(Request $request, Order $order): JsonResponse
    {
        return $this->respond($this->workflow->approve($order, $request->user()), 'approved');
    }

    public function reject(ReasonRequest $request, Order $order): JsonResponse
    {
        return $this->respond($this->workflow->reject($order, $request->user(), $request->string('reason')->toString()), 'rejected');
    }

    public function prepare(Request $request, Order $order): JsonResponse
    {
        return $this->respond($this->workflow->prepare($order, $request->user()), 'preparing');
    }

    public function ready(Request $request, Order $order): JsonResponse
    {
        return $this->respond($this->workflow->ready($order, $request->user()), 'ready_for_pickup');
    }

    public function assignDelivery(AssignDeliveryRequest $request, Order $order): JsonResponse
    {
        $rep = User::query()->with('role')->findOrFail($request->integer('delivery_id'));

        return $this->respond($this->workflow->assignDelivery($order, $request->user(), $rep), 'assigned');
    }

    public function deliveryStatus(DeliveryStatusRequest $request, Order $order): JsonResponse
    {
        Gate::authorize('deliver', $order);
        $status = OrderStatus::from($request->string('status')->toString());

        return $this->respond($this->workflow->updateDeliveryStatus($order, $request->user(), $status, $request->input('notes')), $status->value);
    }

    public function confirmDelivery(ConfirmDeliveryRequest $request, Order $order): JsonResponse
    {
        Gate::authorize('deliver', $order);

        $updated = $this->workflow->confirmDelivery(
            $order,
            $request->user(),
            $request->only(['recipient_name', 'notes']),
            $request->file('proof_image'),
            $request->file('signature_image'),
        );

        return $this->respond($updated, 'delivered');
    }

    public function cancel(ReasonRequest $request, Order $order): JsonResponse
    {
        return $this->respond($this->workflow->cancel($order, $request->user(), $request->string('reason')->toString()), 'cancelled');
    }

    public function createInvoice(PaymentMethodRequest $request, Order $order): JsonResponse
    {
        $invoice = $this->invoices->createForOrder($order, $request->user(), PaymentMethod::from($request->string('payment_method')->toString()));

        return ApiResponse::created(new InvoiceResource($invoice), __('messages.invoices.created'));
    }

    private function respond(Order $order, string $statusKey): JsonResponse
    {
        return ApiResponse::success(
            new OrderResource($order->load(OrderController::DETAIL_RELATIONS)),
            __('messages.orders.moved_to', ['status' => __('messages.status.'.$statusKey)]),
        );
    }
}
