<?php

namespace App\Http\Requests;

use App\Enums\UserStatus;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;
use Illuminate\Validation\Rules\Enum;
use Illuminate\Validation\Rules\Password;

/** Create (POST) and update (PUT) a user. Role restrictions are enforced in UserService. */
class UserRequest extends FormRequest
{
    public function rules(): array
    {
        $creating = $this->isMethod('post');
        $userId = $this->route('user')?->id;

        return [
            'name' => [$creating ? 'required' : 'sometimes', 'string', 'max:255'],
            'email' => [$creating ? 'required' : 'sometimes', 'email:rfc', 'max:255', Rule::unique('users', 'email')->ignore($userId)],
            'phone' => ['nullable', 'string', 'max:30', 'regex:/^\+?[0-9]{8,15}$/', Rule::unique('users', 'phone')->ignore($userId)],
            'password' => [$creating ? 'required' : 'nullable', 'string', Password::min(8)->letters()->numbers()],
            'role_id' => [$creating ? 'required' : 'sometimes', 'integer', Rule::exists('roles', 'id')],
            'status' => ['sometimes', new Enum(UserStatus::class)],
        ];
    }
}
