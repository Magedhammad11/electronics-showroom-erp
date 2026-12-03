<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\AdjustStockRequest;
use App\Http\Requests\StockInRequest;
use App\Http\Resources\InventoryTransactionResource;
use App\Http\Resources\ProductResource;
use App\Models\InventoryTransaction;
use App\Models\Product;
use App\Services\InventoryService;
use App\Support\ApiResponse;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class InventoryController extends Controller
{
    public function __construct(private readonly InventoryService $inventory) {}

    public function transactions(Request $request): JsonResponse
    {
        $request->validate([
            'from' => ['nullable', 'date_format:Y-m-d'],
            'to' => ['nullable', 'date_format:Y-m-d'],
        ]);

        $query = InventoryTransaction::query()->with(['product', 'user', 'order', 'invoice'])
            ->when($request->filled('product_id'), fn (Builder $q) => $q->where('product_id', $request->integer('product_id')))
            ->when($request->filled('type'), fn (Builder $q) => $q->whereIn('type', explode(',', $request->string('type')->toString())))
            ->when($request->filled('order_id'), fn (Builder $q) => $q->where('order_id', $request->integer('order_id')))
            ->when($request->filled('invoice_id'), fn (Builder $q) => $q->where('invoice_id', $request->integer('invoice_id')))
            ->when($request->filled('user_id'), fn (Builder $q) => $q->where('user_id', $request->integer('user_id')))
            ->when($request->filled('from'), fn (Builder $q) => $q->where('created_at', '>=', $request->date('from')->startOfDay()))
            ->when($request->filled('to'), fn (Builder $q) => $q->where('created_at', '<=', $request->date('to')->endOfDay()))
            ->latest('id');

        return ApiResponse::paginated($query->paginate(ApiResponse::perPage($request->integer('per_page'))), InventoryTransactionResource::class);
    }

    public function stockIn(StockInRequest $request, Product $product): JsonResponse
    {
        $tx = $this->inventory->stockIn($product, $request->integer('quantity'), $request->user(), $request->input('notes'));

        return ApiResponse::success([
            'transaction' => new InventoryTransactionResource($tx->load(['product', 'user'])),
            'product' => new ProductResource($product->fresh(['category', 'inventory'])),
        ], __('messages.inventory.stock_added'));
    }

    public function adjust(AdjustStockRequest $request, Product $product): JsonResponse
    {
        $tx = $this->inventory->adjust($product, $request->integer('available_quantity'), $request->string('reason')->toString(), $request->user());

        return ApiResponse::success([
            'transaction' => new InventoryTransactionResource($tx->load(['product', 'user'])),
            'product' => new ProductResource($product->fresh(['category', 'inventory'])),
        ], __('messages.inventory.adjusted'));
    }
}
