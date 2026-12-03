<?php

namespace App\Services;

use App\Exceptions\BusinessException;
use App\Models\Category;
use App\Models\User;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;

class CategoryService
{
    public function __construct(private readonly AuditLogger $audit) {}

    public function create(array $data, User $user): Category
    {
        $category = Category::create($data);
        $this->audit->log('category.created', 'category', $category->id, [], $category->only(['name', 'status']), $user);

        return $category;
    }

    public function update(Category $category, array $data, User $user): Category
    {
        $old = $category->only(['name', 'status']);
        $category->update($data);
        if ($category->getChanges()) {
            $this->audit->log('category.updated', 'category', $category->id, $old, $category->only(['name', 'status']), $user);
        }

        return $category;
    }

    public function updateImage(Category $category, UploadedFile $image, User $user): Category
    {
        $old = $category->image;
        $category->update(['image' => $image->store('categories', 'public')]);
        if ($old) {
            Storage::disk('public')->delete($old);
        }
        $this->audit->log('category.image_updated', 'category', $category->id, ['image' => $old], ['image' => $category->image], $user);

        return $category;
    }

    /** A category that still has products (including archived ones) cannot be deleted. */
    public function delete(Category $category, User $user): void
    {
        if ($category->products()->withTrashed()->exists()) {
            throw new BusinessException(__('messages.categories.has_products'), 'CATEGORY_HAS_PRODUCTS', 409);
        }

        $category->delete();
        $this->audit->log('category.deleted', 'category', $category->id, $category->only(['name', 'status']), [], $user);
    }
}
