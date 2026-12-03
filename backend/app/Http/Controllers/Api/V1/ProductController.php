<?php

namespace App\Http\Controllers\Api\V1;

use App\Enums\Permission;
use App\Enums\RecordStatus;
use App\Http\Controllers\Controller;
use App\Http\Requests\ImageUploadRequest;
use App\Http\Requests\ProductRequest;
use App\Http\Resources\ProductResource;
use App\Models\Product;
use App\Services\ProductService;
use App\Support\ApiResponse;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ProductController extends Controller
{
    private const SORTS = ['name' => ['name', 'asc'], '-name' => ['name', 'desc'], 'created_at' => ['id', 'asc'],
        '-created_at' => ['id', 'desc'], 'selling_price' => ['selling_price', 'asc'], '-selling_price' => ['selling_price', 'desc']];

    public function __construct(private readonly ProductService $products) {}

    public function index(Request $request): JsonResponse
    {
        $canManage = $request->user()->hasPermission(Permission::ProductsManage);
        [$sortColumn, $sortDir] = self::SORTS[$request->string('sort')->toString()] ?? ['name', 'asc'];

        $query = Product::query()->with(['category', 'inventory'])
            ->when(! $canManage, fn (Builder $q) => $q->active())
            ->when($canManage && $request->filled('status'), fn (Builder $q) => $q->where('status', $request->string('status')->toString()))
            ->when($request->filled('category_id'), fn (Builder $q) => $q->where('category_id', $request->integer('category_id')))
            ->when($request->boolean('low_stock'), fn (Builder $q) => $q->whereHas('inventory', fn (Builder $i) => $i->whereColumn('inventories.available_quantity', '<=', 'products.minimum_stock')))
            ->when($request->filled('search'), function (Builder $q) use ($request) {
                $raw = $request->string('search')->trim()->toString();
                $term = '%'.$raw.'%';
                $q->where(fn (Builder $w) => $w->where('name', 'like', $term)
                    ->orWhere('code', 'like', $term)
                    ->orWhere('sku', 'like', $term)
                    ->orWhere('barcode', $raw));
            })
            ->orderBy($sortColumn, $sortDir);

        return ApiResponse::paginated($query->paginate(ApiResponse::perPage($request->integer('per_page'))), ProductResource::class);
    }

    /** Exact match by barcode, QR code, SKU or product code (camera / USB scanner). */
    public function lookup(Request $request): JsonResponse
    {
        $request->validate(['code' => ['required', 'string', 'max:128']]);
        $code = trim($request->string('code')->toString());

        $product = Product::query()->with(['category', 'inventory'])
            ->where(fn (Builder $q) => $q->where('barcode', $code)->orWhere('qr_code', $code)->orWhere('sku', $code)->orWhere('code', $code))
            ->when(! $request->user()->hasPermission(Permission::ProductsManage), fn (Builder $q) => $q->active())
            ->first();

        if (! $product) {
            return ApiResponse::error(__('messages.products.not_found_by_code'), 'NOT_FOUND', 404);
        }

        return ApiResponse::success(new ProductResource($product));
    }

    public function show(Request $request, Product $product): JsonResponse
    {
        if ($product->status !== RecordStatus::Active && ! $request->user()->hasPermission(Permission::ProductsManage)) {
            abort(404);
        }

        return ApiResponse::success(new ProductResource($product->load(['category', 'inventory'])));
    }

    public function store(ProductRequest $request): JsonResponse
    {
        return ApiResponse::created(new ProductResource($this->products->create($request->validated(), $request->user())));
    }

    public function update(ProductRequest $request, Product $product): JsonResponse
    {
        return ApiResponse::success(new ProductResource($this->products->update($product, $request->validated(), $request->user())), __('messages.updated'));
    }

    public function uploadImage(ImageUploadRequest $request, Product $product): JsonResponse
    {
        return ApiResponse::success(new ProductResource($this->products->updateImage($product, $request->file('image'), $request->user())), __('messages.updated'));
    }

    public function destroy(Request $request, Product $product): JsonResponse
    {
        $this->products->delete($product, $request->user());

        return ApiResponse::success(null, __('messages.deleted'));
    }
}
