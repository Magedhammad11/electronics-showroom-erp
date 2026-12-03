<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class ReportRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'from' => ['nullable', 'date_format:Y-m-d'],
            'to' => ['nullable', 'date_format:Y-m-d', 'after_or_equal:from'],
            'group_by' => ['nullable', Rule::in(['day', 'month'])],
            'limit' => ['nullable', 'integer', 'min:1', 'max:100'],
            'product_id' => ['nullable', 'integer'],
        ];
    }
}
