<?php

namespace Tests\Feature;

use App\Enums\RoleName;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AuthTest extends TestCase
{
    use RefreshDatabase;

    public function test_login_with_email_returns_token_role_and_permissions(): void
    {
        $user = $this->userWithRole(RoleName::Technician, ['email' => 'tech@almas.test']);

        $response = $this->postJson('/api/v1/auth/login', [
            'login' => 'tech@almas.test', 'password' => 'password', 'device_name' => 'phpunit',
        ]);

        $response->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.user.id', $user->id)
            ->assertJsonPath('data.user.role.name', 'technician')
            ->assertJsonStructure(['data' => ['token', 'expires_at', 'user' => ['permissions']]]);

        $this->assertContains('orders.create', $response->json('data.user.permissions'));
        $this->assertNotContains('orders.approve', $response->json('data.user.permissions'));
    }

    public function test_login_with_phone(): void
    {
        $this->userWithRole(RoleName::Delivery, ['phone' => '01099998888']);

        $this->postJson('/api/v1/auth/login', ['login' => '01099998888', 'password' => 'password', 'device_name' => 'x'])
            ->assertOk()->assertJsonPath('data.user.role.name', 'delivery');
    }

    public function test_wrong_password_and_unknown_user_get_the_same_error(): void
    {
        $this->userWithRole(RoleName::Manager, ['email' => 'm@almas.test']);

        $wrong = $this->postJson('/api/v1/auth/login', ['login' => 'm@almas.test', 'password' => 'nope', 'device_name' => 'x']);
        $unknown = $this->postJson('/api/v1/auth/login', ['login' => 'ghost@almas.test', 'password' => 'nope', 'device_name' => 'x']);

        $wrong->assertStatus(422)->assertJsonPath('code', 'INVALID_CREDENTIALS');
        $unknown->assertStatus(422)->assertJsonPath('code', 'INVALID_CREDENTIALS');
        $this->assertSame($wrong->json('message'), $unknown->json('message'));
    }

    public function test_inactive_user_cannot_login_and_existing_token_is_blocked(): void
    {
        $user = $this->userWithRole(RoleName::Technician, ['email' => 'off@almas.test']);
        $token = $user->createToken('device')->plainTextToken;

        $user->update(['status' => 'inactive']);

        $this->postJson('/api/v1/auth/login', ['login' => 'off@almas.test', 'password' => 'password', 'device_name' => 'x'])
            ->assertStatus(403)->assertJsonPath('code', 'ACCOUNT_INACTIVE');

        $this->getJson('/api/v1/auth/me', ['Authorization' => "Bearer {$token}"])
            ->assertStatus(403)->assertJsonPath('code', 'ACCOUNT_INACTIVE');
    }

    public function test_me_requires_token_and_logout_revokes_it(): void
    {
        $this->getJson('/api/v1/auth/me')->assertStatus(401)->assertJsonPath('code', 'UNAUTHENTICATED');

        $user = $this->userWithRole(RoleName::Manager);
        $token = $user->createToken('device')->plainTextToken;
        $headers = ['Authorization' => "Bearer {$token}"];

        $this->getJson('/api/v1/auth/me', $headers)->assertOk()->assertJsonPath('data.id', $user->id);
        $this->postJson('/api/v1/auth/logout', [], $headers)->assertOk();

        $this->assertDatabaseCount('personal_access_tokens', 0);
    }

    public function test_change_password_requires_current_password(): void
    {
        $user = $this->actingAsRole(RoleName::Technician);

        $this->putJson('/api/v1/auth/password', [
            'current_password' => 'wrong', 'password' => 'NewPass123', 'password_confirmation' => 'NewPass123',
        ])->assertStatus(422)->assertJsonPath('code', 'VALIDATION_ERROR');

        $this->putJson('/api/v1/auth/password', [
            'current_password' => 'password', 'password' => 'NewPass123', 'password_confirmation' => 'NewPass123',
        ])->assertOk();

        $this->assertTrue(\Hash::check('NewPass123', $user->fresh()->password));
    }

    public function test_login_is_rate_limited(): void
    {
        $this->userWithRole(RoleName::Manager, ['email' => 'rl@almas.test']);

        for ($i = 0; $i < 5; $i++) {
            $this->postJson('/api/v1/auth/login', ['login' => 'rl@almas.test', 'password' => 'bad', 'device_name' => 'x'])->assertStatus(422);
        }

        $this->postJson('/api/v1/auth/login', ['login' => 'rl@almas.test', 'password' => 'bad', 'device_name' => 'x'])
            ->assertStatus(429)->assertJsonPath('code', 'TOO_MANY_REQUESTS');
    }

    public function test_messages_follow_accept_language(): void
    {
        $this->getJson('/api/v1/auth/me', ['Accept-Language' => 'ar'])
            ->assertStatus(401)->assertJsonPath('message', 'برجاء تسجيل الدخول للمتابعة.');
    }

    public function test_device_token_registration(): void
    {
        $user = $this->actingAsRole(RoleName::Delivery);

        $this->postJson('/api/v1/auth/device-tokens', ['token' => 'fcm-token-1', 'platform' => 'android'])->assertOk();
        $this->assertDatabaseHas('device_tokens', ['user_id' => $user->id, 'token' => 'fcm-token-1']);

        $this->deleteJson('/api/v1/auth/device-tokens', ['token' => 'fcm-token-1'])->assertOk();
        $this->assertDatabaseMissing('device_tokens', ['token' => 'fcm-token-1']);
    }
}
