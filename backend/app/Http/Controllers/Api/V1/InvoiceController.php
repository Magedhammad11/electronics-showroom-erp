<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\ReasonRequest;
use App\Http\Resources\AuditLogResource;
use App\Http\Resources\InvoiceResource;
use App\Models\AuditLog;
use App\Models\Invoice;
use App\Services\InvoiceService;
use App\Support\ApiResponse;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class InvoiceController extends Controller
{
    private const DETAIL_RELATIONS = ['items.product', 'creator', 'canceller', 'order'];

    public function __construct(private readonly InvoiceService $invoices) {}

    public function index(Request $request): JsonResponse
    {
        $request->validate([
            'from' => ['nullable', 'date_format:Y-m-d'],
            'to' => ['nullable', 'date_format:Y-m-d'],
        ]);

        $query = Invoice::query()->with(['creator', 'order'])
            ->when($request->filled('payment_method'), fn (Builder $q) => $q->where('payment_method', $request->string('payment_method')->toString()))
            ->when($request->filled('status'), fn (Builder $q) => $q->where('status', $request->string('status')->toString()))
            ->when($request->filled('source'), fn (Builder $q) => $q->where('source', $request->string('source')->toString()))
            ->when($request->filled('from'), fn (Builder $q) => $q->where('created_at', '>=', $request->date('from')->startOfDay()))
            ->when($request->filled('to'), fn (Builder $q) => $q->where('created_at', '<=', $request->date('to')->endOfDay()))
            ->when($request->filled('search'), function (Builder $q) use ($request) {
                $term = '%'.$request->string('search')->trim()->toString().'%';
                $q->where(fn (Builder $w) => $w->where('invoice_number', 'like', $term)
                    ->orWhere('customer_name', 'like', $term)
                    ->orWhere('customer_phone', 'like', $term));
            })
            ->latest('id');

        return ApiResponse::paginated($query->paginate(ApiResponse::perPage($request->integer('per_page'))), InvoiceResource::class);
    }

    public function show(Invoice $invoice): JsonResponse
    {
        return ApiResponse::success(new InvoiceResource($invoice->load(self::DETAIL_RELATIONS)));
    }

    public function printed(Request $request, Invoice $invoice): JsonResponse
    {
        $invoice = $this->invoices->markPrinted($invoice, $request->user());

        return ApiResponse::success(new InvoiceResource($invoice->load(self::DETAIL_RELATIONS)));
    }

    public function cancel(ReasonRequest $request, Invoice $invoice): JsonResponse
    {
        $invoice = $this->invoices->cancel($invoice, $request->user(), $request->string('reason')->toString());

        return ApiResponse::success(new InvoiceResource($invoice->load(self::DETAIL_RELATIONS)), __('messages.invoices.cancelled'));
    }

    /** Audit trail of the invoice (creation, prints, cancellation). */
    public function history(Invoice $invoice): JsonResponse
    {
        $logs = AuditLog::query()->with('user')
            ->where('entity_type', 'invoice')
            ->where('entity_id', $invoice->id)
            ->orderBy('id')
            ->get();

        return ApiResponse::success(AuditLogResource::collection($logs));
    }
}
