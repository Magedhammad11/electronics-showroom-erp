<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class ConfirmDeliveryRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'recipient_name' => ['nullable', 'string', 'max:150'],
            'notes' => ['nullable', 'string', 'max:1000'],
            'proof_image' => ['nullable', 'file', 'image', 'mimes:jpg,jpeg,png,webp', 'max:6144'],
            'signature_image' => ['nullable', 'file', 'image', 'mimes:png,jpg,jpeg', 'max:2048'],
        ];
    }
}
