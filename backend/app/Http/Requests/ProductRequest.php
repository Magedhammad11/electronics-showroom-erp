<?php

namespace App\Http\Requests;

use App\Enums\RecordStatus;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;
use Illuminate\Validation\Rules\Enum;

/**
 * Codes stay unique across archived products too, so old invoices/orders never become ambiguous.
 */
class ProductRequest extends FormRequest
{
    public function rules(): array
    {
        $creating = $this->isMethod('post');
        $id = $this->route('product')?->id;
        $req = $creating ? 'required' : 'sometimes';

        return [
            'category_id' => [$req, 'integer', Rule::exists('categories', 'id')->whereNull('deleted_at')],
            'name' => [$req, 'string', 'max:255'],
            'code' => [$req, 'string', 'max:64', 'regex:/^[A-Za-z0-9._-]+$/', Rule::unique('products', 'code')->ignore($id)],
            'sku' => [$req, 'string', 'max:64', Rule::unique('products', 'sku')->ignore($id)],
            'barcode' => ['nullable', 'string', 'max:64', Rule::unique('products', 'barcode')->ignore($id)],
            'description' => ['nullable', 'string', 'max:5000'],
            'purchase_price' => [$req, 'numeric', 'min:0', 'max:9999999999.99', 'decimal:0,2'],
            'selling_price' => [$req, 'numeric', 'min:0', 'max:9999999999.99', 'decimal:0,2'],
            'minimum_stock' => [$creating ? 'nullable' : 'sometimes', 'integer', 'min:0', 'max:1000000'],
            'status' => ['sometimes', new Enum(RecordStatus::class)],
            'initial_quantity' => $creating ? ['nullable', 'integer', 'min:0', 'max:1000000'] : ['prohibited'],
        ];
    }
}
