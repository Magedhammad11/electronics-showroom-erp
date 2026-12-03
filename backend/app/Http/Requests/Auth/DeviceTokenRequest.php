<?php

namespace App\Http\Requests\Auth;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class DeviceTokenRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'token' => ['required', 'string', 'max:255'],
            'platform' => [$this->isMethod('post') ? 'required' : 'nullable', Rule::in(['android', 'ios', 'web'])],
        ];
    }
}
