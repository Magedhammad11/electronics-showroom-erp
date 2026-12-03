<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\StoreOrderRequest;
use App\Http\Resources\OrderResource;
use App\Models\Order;
use App\Services\OrderService;
use App\Services\OrderWorkflowService;
use App\Support\ApiResponse;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Gate;
use Illuminate\Support\Facades\Storage;
use Symfony\Component\HttpFoundation\StreamedResponse;

class OrderController extends Controller
{
    public const DETAIL_RELATIONS = ['items.product', 'history.user', 'technician', 'delivery', 'approver', 'canceller', 'invoice'];

    public function __construct(private readonly OrderService $orders) {}

    public function index(Request $request): JsonResponse
    {
        $request->validate([
            'from' => ['nullable', 'date_format:Y-m-d'],
            'to' => ['nullable', 'date_format:Y-m-d'],
        ]);

        $query = Order::query()->visibleTo($request->user())
            ->with(['technician', 'delivery'])
            ->withCount('items')
            ->when($request->filled('status'), fn (Builder $q) => $q->whereIn('status', explode(',', $request->string('status')->toString())))
            ->when($request->filled('technician_id'), fn (Builder $q) => $q->where('technician_id', $request->integer('technician_id')))
            ->when($request->filled('delivery_id'), fn (Builder $q) => $q->where('delivery_id', $request->integer('delivery_id')))
            ->when($request->filled('from'), fn (Builder $q) => $q->where('created_at', '>=', $request->date('from')->startOfDay()))
            ->when($request->filled('to'), fn (Builder $q) => $q->where('created_at', '<=', $request->date('to')->endOfDay()))
            ->when($request->filled('search'), function (Builder $q) use ($request) {
                $term = '%'.$request->string('search')->trim()->toString().'%';
                $q->where(fn (Builder $w) => $w->where('order_number', 'like', $term)
                    ->orWhere('customer_name', 'like', $term)
                    ->orWhere('customer_phone', 'like', $term));
            })
            ->latest('id');

        return ApiResponse::paginated($query->paginate(ApiResponse::perPage($request->integer('per_page'))), OrderResource::class);
    }

    public function store(StoreOrderRequest $request): JsonResponse
    {
        $order = $this->orders->create($request->user(), $request->validated());

        return ApiResponse::created(new OrderResource($order->load(self::DETAIL_RELATIONS)), __('messages.orders.created'));
    }

    public function show(Order $order): JsonResponse
    {
        Gate::authorize('view', $order);

        return ApiResponse::success(new OrderResource($order->load(self::DETAIL_RELATIONS)));
    }

    /** Serves a private delivery-proof file through a temporary signed URL (see OrderResource). */
    public function proof(Order $order, string $type): StreamedResponse
    {
        $path = match ($type) {
            'proof' => $order->delivery_proof_path,
            'signature' => $order->signature_path,
            default => null,
        };

        abort_if(! $path || ! Storage::disk(OrderWorkflowService::PROOF_DISK)->exists($path), 404);

        return Storage::disk(OrderWorkflowService::PROOF_DISK)->response($path, null, [
            'Cache-Control' => 'private, max-age=600',
        ]);
    }
}
