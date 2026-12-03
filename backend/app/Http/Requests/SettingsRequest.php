<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class SettingsRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'store_name' => ['sometimes', 'required', 'string', 'max:150'],
            'store_phone' => ['sometimes', 'nullable', 'string', 'max:50'],
            'store_address' => ['sometimes', 'nullable', 'string', 'max:500'],
            'tax_number' => ['sometimes', 'nullable', 'string', 'max:50'],
            'delivery_proof_required' => ['sometimes', 'boolean'],
            'low_stock_alerts' => ['sometimes', 'boolean'],
        ];
    }
}
