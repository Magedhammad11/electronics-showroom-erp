<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\SettingsRequest;
use App\Services\SettingsService;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;

class SettingController extends Controller
{
    public function __construct(private readonly SettingsService $settings) {}

    public function index(): JsonResponse
    {
        return ApiResponse::success($this->settings->all());
    }

    /** Public branding for the login screen (white-label): the showroom name only. */
    public function publicInfo(): JsonResponse
    {
        return ApiResponse::success(['store_name' => $this->settings->get('store_name')]);
    }

    public function update(SettingsRequest $request): JsonResponse
    {
        return ApiResponse::success($this->settings->update($request->validated(), $request->user()), __('messages.updated'));
    }
}
