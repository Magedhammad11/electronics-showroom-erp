<?php

namespace App\Http\Controllers\Api\V1;

use App\Enums\Permission;
use App\Enums\RecordStatus;
use App\Http\Controllers\Controller;
use App\Http\Requests\CategoryRequest;
use App\Http\Requests\ImageUploadRequest;
use App\Http\Resources\CategoryResource;
use App\Models\Category;
use App\Services\CategoryService;
use App\Support\ApiResponse;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class CategoryController extends Controller
{
    public function __construct(private readonly CategoryService $categories) {}

    public function index(Request $request): JsonResponse
    {
        $canManage = $request->user()->hasPermission(Permission::CategoriesManage);

        $query = Category::query()
            ->withCount(['products' => fn (Builder $q) => $canManage ? $q : $q->where('status', RecordStatus::Active->value)])
            ->when(! $canManage, fn (Builder $q) => $q->where('status', RecordStatus::Active->value))
            ->when($canManage && $request->filled('status'), fn (Builder $q) => $q->where('status', $request->string('status')->toString()))
            ->when($request->filled('search'), fn (Builder $q) => $q->where('name', 'like', '%'.$request->string('search')->trim()->toString().'%'))
            ->orderBy('name');

        if ($request->boolean('all')) {
            return ApiResponse::success(CategoryResource::collection($query->get()));
        }

        return ApiResponse::paginated($query->paginate(ApiResponse::perPage($request->integer('per_page'))), CategoryResource::class);
    }

    public function show(Request $request, Category $category): JsonResponse
    {
        if ($category->status !== RecordStatus::Active && ! $request->user()->hasPermission(Permission::CategoriesManage)) {
            abort(404);
        }

        return ApiResponse::success(new CategoryResource($category->loadCount('products')));
    }

    public function store(CategoryRequest $request): JsonResponse
    {
        return ApiResponse::created(new CategoryResource($this->categories->create($request->validated(), $request->user())));
    }

    public function update(CategoryRequest $request, Category $category): JsonResponse
    {
        return ApiResponse::success(new CategoryResource($this->categories->update($category, $request->validated(), $request->user())), __('messages.updated'));
    }

    public function uploadImage(ImageUploadRequest $request, Category $category): JsonResponse
    {
        return ApiResponse::success(new CategoryResource($this->categories->updateImage($category, $request->file('image'), $request->user())), __('messages.updated'));
    }

    public function destroy(Request $request, Category $category): JsonResponse
    {
        $this->categories->delete($category, $request->user());

        return ApiResponse::success(null, __('messages.deleted'));
    }
}
