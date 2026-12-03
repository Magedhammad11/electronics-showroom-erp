<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('orders', function (Blueprint $table) {
            $table->id();
            $table->string('order_number', 32)->nullable()->unique();
            $table->foreignId('technician_id')->constrained('users')->restrictOnDelete();
            $table->foreignId('delivery_id')->nullable()->constrained('users')->nullOnDelete();

            $table->string('customer_name', 150);
            $table->string('customer_phone', 30)->index();
            $table->string('governorate', 100);
            $table->string('city', 100);
            $table->string('area', 150);
            $table->text('address');
            $table->decimal('latitude', 10, 7)->nullable();
            $table->decimal('longitude', 10, 7)->nullable();
            $table->text('work_description')->nullable();
            $table->text('notes')->nullable();

            $table->string('status', 30)->index();
            $table->decimal('total_amount', 12, 2)->default(0);

            $table->text('rejection_reason')->nullable();
            $table->foreignId('approved_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamp('approved_at')->nullable();
            $table->timestamp('assigned_at')->nullable();

            $table->timestamp('delivered_at')->nullable();
            $table->string('recipient_name', 150)->nullable();
            $table->string('delivery_proof_path')->nullable();
            $table->string('signature_path')->nullable();
            $table->text('delivery_notes')->nullable();

            $table->text('cancellation_reason')->nullable();
            $table->foreignId('cancelled_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamp('cancelled_at')->nullable();

            // Stock-effect markers: each can be set exactly once (business rules 4 & 5).
            $table->timestamp('stock_reserved_at')->nullable();
            $table->timestamp('stock_released_at')->nullable();
            $table->timestamp('stock_committed_at')->nullable();

            $table->timestamps();

            $table->index(['technician_id', 'status']);
            $table->index(['delivery_id', 'status']);
            $table->index('created_at');
        });

        Schema::create('order_items', function (Blueprint $table) {
            $table->id();
            $table->foreignId('order_id')->constrained()->cascadeOnDelete();
            $table->foreignId('product_id')->constrained()->restrictOnDelete();
            $table->string('product_name');
            $table->string('product_code', 64);
            $table->unsignedInteger('quantity');
            $table->decimal('unit_price', 12, 2);
            $table->decimal('total_price', 12, 2);
            $table->timestamps();

            $table->unique(['order_id', 'product_id']);
        });

        Schema::create('order_status_histories', function (Blueprint $table) {
            $table->id();
            $table->foreignId('order_id')->constrained()->cascadeOnDelete();
            $table->string('from_status', 30)->nullable();
            $table->string('to_status', 30);
            $table->foreignId('user_id')->nullable()->constrained()->nullOnDelete();
            $table->text('notes')->nullable();
            $table->timestamp('created_at')->useCurrent();

            $table->index(['order_id', 'created_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('order_status_histories');
        Schema::dropIfExists('order_items');
        Schema::dropIfExists('orders');
    }
};
