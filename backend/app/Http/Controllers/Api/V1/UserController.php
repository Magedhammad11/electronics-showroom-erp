<?php

namespace App\Http\Controllers\Api\V1;

use App\Enums\RoleName;
use App\Http\Controllers\Controller;
use App\Http\Requests\UserRequest;
use App\Http\Resources\UserBriefResource;
use App\Http\Resources\UserResource;
use App\Models\User;
use App\Services\UserService;
use App\Support\ApiResponse;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class UserController extends Controller
{
    public function __construct(private readonly UserService $users) {}

    public function index(Request $request): JsonResponse
    {
        $actor = $request->user();

        $query = User::query()->with('role.permissions')
            ->when(! $actor->isSuperAdmin(), fn (Builder $q) => $q->whereHas('role', fn (Builder $r) => $r->whereIn('name', [RoleName::Technician->value, RoleName::Delivery->value])))
            ->when($request->filled('role'), fn (Builder $q) => $q->whereHas('role', fn (Builder $r) => $r->where('name', $request->string('role')->toString())))
            ->when($request->filled('status'), fn (Builder $q) => $q->where('status', $request->string('status')->toString()))
            ->when($request->filled('search'), function (Builder $q) use ($request) {
                $term = '%'.$request->string('search')->trim()->toString().'%';
                $q->where(fn (Builder $w) => $w->where('name', 'like', $term)->orWhere('email', 'like', $term)->orWhere('phone', 'like', $term));
            })
            ->orderBy('name');

        return ApiResponse::paginated($query->paginate(ApiResponse::perPage($request->integer('per_page'))), UserResource::class);
    }

    public function store(UserRequest $request): JsonResponse
    {
        return ApiResponse::created(new UserResource($this->users->create($request->validated(), $request->user())));
    }

    public function show(Request $request, User $user): JsonResponse
    {
        $this->users->assertCanManageRole($request->user(), $user->role);

        return ApiResponse::success(new UserResource($user->load('role')));
    }

    public function update(UserRequest $request, User $user): JsonResponse
    {
        return ApiResponse::success(new UserResource($this->users->update($user, $request->validated(), $request->user())), __('messages.updated'));
    }

    public function destroy(Request $request, User $user): JsonResponse
    {
        $this->users->delete($user, $request->user());

        return ApiResponse::success(null, __('messages.deleted'));
    }

    /** Active delivery representatives (for order assignment). */
    public function deliveryReps(): JsonResponse
    {
        $reps = User::query()->active()->withRole(RoleName::Delivery)->orderBy('name')->get();

        return ApiResponse::success(UserBriefResource::collection($reps));
    }
}
