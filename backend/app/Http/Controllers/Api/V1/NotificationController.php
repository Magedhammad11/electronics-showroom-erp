<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\NotificationResource;
use App\Models\UserNotification;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class NotificationController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $query = UserNotification::query()
            ->where('user_id', $request->user()->id)
            ->when($request->boolean('unread'), fn ($q) => $q->whereNull('read_at'))
            ->latest('id');

        return ApiResponse::paginated($query->paginate(ApiResponse::perPage($request->integer('per_page'))), NotificationResource::class);
    }

    public function unreadCount(Request $request): JsonResponse
    {
        $count = UserNotification::query()->where('user_id', $request->user()->id)->whereNull('read_at')->count();

        return ApiResponse::success(['count' => $count]);
    }

    public function markRead(Request $request, int $id): JsonResponse
    {
        $notification = UserNotification::query()->where('user_id', $request->user()->id)->findOrFail($id);
        if (! $notification->read_at) {
            $notification->forceFill(['read_at' => now()])->save();
        }

        return ApiResponse::success(new NotificationResource($notification));
    }

    public function markAllRead(Request $request): JsonResponse
    {
        UserNotification::query()->where('user_id', $request->user()->id)->whereNull('read_at')->update(['read_at' => now()]);

        return ApiResponse::success(['count' => 0]);
    }
}
