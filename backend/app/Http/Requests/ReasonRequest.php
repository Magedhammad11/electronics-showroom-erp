<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

/** Reject / cancel actions: a reason is mandatory. */
class ReasonRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'reason' => ['required', 'string', 'min:3', 'max:1000'],
        ];
    }
}
