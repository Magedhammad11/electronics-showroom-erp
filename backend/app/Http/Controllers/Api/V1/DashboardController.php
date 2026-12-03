<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\OrderResource;
use App\Http\Resources\ProductResource;
use App\Services\DashboardService;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class DashboardController extends Controller
{
    public function __construct(private readonly DashboardService $dashboard) {}

    public function manager(): JsonResponse
    {
        $data = $this->dashboard->manager();
        $data['low_stock_products'] = ProductResource::collection($data['low_stock_products']);
        $data['recent_orders'] = OrderResource::collection($data['recent_orders']);

        return ApiResponse::success($data);
    }

    public function technician(Request $request): JsonResponse
    {
        $data = $this->dashboard->technician($request->user());
        $data['recent_orders'] = OrderResource::collection($data['recent_orders']);

        return ApiResponse::success($data);
    }

    public function delivery(Request $request): JsonResponse
    {
        $data = $this->dashboard->delivery($request->user());
        $data['recent_orders'] = OrderResource::collection($data['recent_orders']);

        return ApiResponse::success($data);
    }
}
