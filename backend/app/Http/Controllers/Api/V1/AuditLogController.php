<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\AuditLogResource;
use App\Models\AuditLog;
use App\Support\ApiResponse;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class AuditLogController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $request->validate([
            'from' => ['nullable', 'date_format:Y-m-d'],
            'to' => ['nullable', 'date_format:Y-m-d'],
        ]);

        $query = AuditLog::query()->with('user')
            ->when($request->filled('entity_type'), fn (Builder $q) => $q->where('entity_type', $request->string('entity_type')->toString()))
            ->when($request->filled('entity_id'), fn (Builder $q) => $q->where('entity_id', $request->integer('entity_id')))
            ->when($request->filled('user_id'), fn (Builder $q) => $q->where('user_id', $request->integer('user_id')))
            ->when($request->filled('action'), fn (Builder $q) => $q->where('action', 'like', $request->string('action')->toString().'%'))
            ->when($request->filled('from'), fn (Builder $q) => $q->where('created_at', '>=', $request->date('from')->startOfDay()))
            ->when($request->filled('to'), fn (Builder $q) => $q->where('created_at', '<=', $request->date('to')->endOfDay()))
            ->latest('id');

        return ApiResponse::paginated($query->paginate(ApiResponse::perPage($request->integer('per_page'))), AuditLogResource::class);
    }
}
