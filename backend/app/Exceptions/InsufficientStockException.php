<?php

namespace App\Exceptions;

class InsufficientStockException extends BusinessException
{
    /**
     * @param  list<array{product_id:int, product_name:string, requested:int, available:int}>  $shortages
     */
    public function __construct(public readonly array $shortages)
    {
        $errors = [];
        foreach ($shortages as $s) {
            $errors['product_'.$s['product_id']] = [__('messages.inventory.insufficient', [
                'name' => $s['product_name'],
                'available' => $s['available'],
                'requested' => $s['requested'],
            ])];
        }

        parent::__construct(__('messages.inventory.insufficient_title'), 'INSUFFICIENT_STOCK', 409, $errors);
    }
}
