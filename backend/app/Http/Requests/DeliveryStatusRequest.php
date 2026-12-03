<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class DeliveryStatusRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'status' => ['required', Rule::in(['received', 'out_for_delivery', 'arrived'])],
            'notes' => ['nullable', 'string', 'max:1000'],
        ];
    }
}
