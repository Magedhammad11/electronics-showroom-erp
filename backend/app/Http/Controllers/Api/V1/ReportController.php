<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\ReportRequest;
use App\Http\Resources\ProductResource;
use App\Services\ReportService;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Symfony\Component\HttpFoundation\StreamedResponse;

class ReportController extends Controller
{
    public const EXPORTABLE = ['sales', 'best-selling', 'low-stock', 'inventory-movement', 'technicians', 'delivery'];

    public function __construct(private readonly ReportService $reports) {}

    public function summary(ReportRequest $request): JsonResponse
    {
        return ApiResponse::success($this->reports->summary($this->range($request)));
    }

    public function sales(ReportRequest $request): JsonResponse
    {
        return ApiResponse::success($this->reports->sales($this->range($request), $request->input('group_by', 'day')));
    }

    public function bestSelling(ReportRequest $request): JsonResponse
    {
        return ApiResponse::success($this->reports->bestSelling($this->range($request), $request->integer('limit', 10)));
    }

    public function lowStock(): JsonResponse
    {
        return ApiResponse::success(ProductResource::collection($this->reports->lowStock()));
    }

    public function inventoryMovement(ReportRequest $request): JsonResponse
    {
        return ApiResponse::success($this->reports->inventoryMovement($this->range($request), $request->filled('product_id') ? $request->integer('product_id') : null));
    }

    public function technicians(ReportRequest $request): JsonResponse
    {
        return ApiResponse::success($this->reports->technicians($this->range($request)));
    }

    public function delivery(ReportRequest $request): JsonResponse
    {
        return ApiResponse::success($this->reports->delivery($this->range($request)));
    }

    /** CSV download (UTF-8 with BOM so Excel shows Arabic correctly). */
    public function export(ReportRequest $request, string $type): StreamedResponse
    {
        abort_unless(in_array($type, self::EXPORTABLE, true), 404);

        $range = $this->range($request);
        [$headers, $rows] = $this->reports->exportRows($type, $range, $request->only(['group_by', 'limit', 'product_id']));
        $filename = sprintf('report-%s-%s_%s.csv', $type, $range[0]->format('Ymd'), $range[1]->format('Ymd'));

        return response()->streamDownload(function () use ($headers, $rows) {
            $out = fopen('php://output', 'w');
            fwrite($out, "\xEF\xBB\xBF");
            fputcsv($out, $headers, escape: '');
            foreach ($rows as $row) {
                fputcsv($out, array_map(fn ($v) => $this->safeCell($v), array_values((array) $row)), escape: '');
            }
            fclose($out);
        }, $filename, ['Content-Type' => 'text/csv; charset=UTF-8']);
    }

    private function range(ReportRequest $request): array
    {
        return $this->reports->range($request->input('from'), $request->input('to'));
    }

    /** Neutralise spreadsheet formula injection in exported text cells. */
    private function safeCell(mixed $value): mixed
    {
        if (is_string($value) && $value !== '' && in_array($value[0], ['=', '+', '-', '@'], true)) {
            return "'".$value;
        }

        return $value;
    }
}
