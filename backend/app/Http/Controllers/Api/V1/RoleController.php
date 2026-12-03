<?php

namespace App\Http\Controllers\Api\V1;

use App\Enums\Permission as PermissionName;
use App\Enums\RoleName;
use App\Http\Controllers\Controller;
use App\Http\Requests\RoleRequest;
use App\Http\Resources\RoleResource;
use App\Models\Permission;
use App\Models\Role;
use App\Services\RoleService;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class RoleController extends Controller
{
    public function __construct(private readonly RoleService $roles) {}

    public function index(Request $request): JsonResponse
    {
        // Without roles.manage (e.g. a manager creating staff) only the assignable roles are listed.
        if (! $request->user()->hasPermission(PermissionName::RolesManage)) {
            $roles = Role::query()->whereIn('name', [RoleName::Technician->value, RoleName::Delivery->value])->orderBy('id')->get();

            return ApiResponse::success(RoleResource::collection($roles));
        }

        return ApiResponse::success(RoleResource::collection(Role::query()->with('permissions')->withCount('users')->orderBy('id')->get()));
    }

    public function store(RoleRequest $request): JsonResponse
    {
        return ApiResponse::created(new RoleResource($this->roles->create($request->validated(), $request->user())));
    }

    public function update(RoleRequest $request, Role $role): JsonResponse
    {
        return ApiResponse::success(new RoleResource($this->roles->update($role, $request->validated(), $request->user())), __('messages.updated'));
    }

    public function destroy(Request $request, Role $role): JsonResponse
    {
        $this->roles->delete($role, $request->user());

        return ApiResponse::success(null, __('messages.deleted'));
    }

    public function permissions(): JsonResponse
    {
        return ApiResponse::success(
            Permission::query()->orderBy('group')->orderBy('name')->get(['id', 'name', 'group', 'description'])
        );
    }
}
