<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\PosCheckoutRequest;
use App\Http\Resources\InvoiceResource;
use App\Services\PosService;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;

class PosController extends Controller
{
    public function __construct(private readonly PosService $pos) {}

    public function checkout(PosCheckoutRequest $request): JsonResponse
    {
        $invoice = $this->pos->checkout($request->user(), $request->validated());

        return ApiResponse::created(new InvoiceResource($invoice), __('messages.pos.completed'));
    }
}
