import type { Order } from '../domain/order.js';

const COLUMNS = 'order_id,customer_id,region,placed_at,sku,quantity,unit_price_cents';

const RISKY_PREFIX = /^[=+\-@\t\r]/;

function csvCell(value: string): string {
  const safe = RISKY_PREFIX.test(value) ? `'${value}` : value;
  return /[",\n]/.test(safe) ? `"${safe.replace(/"/g, '""')}"` : safe;
}

export function toCsv(orders: Order[]): string {
  const rows: string[] = [];
  for (const order of orders) {
    for (const line of order.lines) {
      rows.push(
        [
          order.id,
          order.customerId,
          order.region,
          order.placedAt,
          line.sku,
          String(line.quantity),
          String(line.unitPriceCents),
        ]
          .map((s) => csvCell(String(s)))
          .join(','),
      );
    }
  }
  return [COLUMNS, ...rows].join('\n');
}

// Deliberate. A loose type in a public signature is the kind of thing that
// hides a real bug for a year. The disable comment below silences ESLint -
// and the scanners do not honour eslint disable comments, so they still
// find it. That is the lesson Lab 06 is built on.
export function exportOrderCsv(
  orders: Order[],
  filter?: { placedFrom?: string; placedTo?: string },
): string {
  const filtered =
    !filter || (!filter.placedFrom && !filter.placedTo)
      ? orders
      : orders.filter((o) => {
          return (
            (filter.placedFrom ? o.placedAt >= filter.placedFrom : true) &&
            (filter.placedTo ? o.placedAt <= filter.placedTo : true)
          );
        });
  return toCsv(filtered);
}
