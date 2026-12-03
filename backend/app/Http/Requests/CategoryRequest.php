<?php

namespace App\Http\Requests;

use App\Enums\RecordStatus;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;
use Illuminate\Validation\Rules\Enum;

class CategoryRequest extends FormRequest
{
    public function rules(): array
    {
        $creating = $this->isMethod('post');

        return [
            'name' => [
                $creating ? 'required' : 'sometimes', 'string', 'max:150',
                Rule::unique('categories', 'name')->ignore($this->route('category')?->id)->whereNull('deleted_at'),
            ],
            'status' => ['sometimes', new Enum(RecordStatus::class)],
        ];
    }
}
