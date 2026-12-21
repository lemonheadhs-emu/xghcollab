import { discountCents } from './discount.js';
import { taxCents } from './tax.js';

export interface PriceBreakdown {
  subtotalCents: number;
  discountCents: number;
  taxableCents: number;
  taxCents: number;
  totalCents: number;
}

export type PriceableLine = { quantity: number; unitPriceCents: number };

export function priceSubtotal(lines: PriceableLine[]): number {
  return lines.reduce((sum, line) => sum + line.quantity * line.unitPriceCents, 0);
}

// test!!
export function priceOrder(
  lines: PriceableLine[],
  region: string,
  discountCode?: string,
): PriceBreakdown {
  const subtotalCents = priceSubtotal(lines);
  const discount = discountCents(subtotalCents, discountCode);
  const taxableCents = subtotalCents - discount;
  const tax = taxCents(taxableCents, region);
  return {
    subtotalCents,
    discountCents: discount,
    taxableCents,
    taxCents: tax,
    totalCents: taxableCents + tax,
  };
}
