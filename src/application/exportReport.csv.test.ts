import { describe, expect, it } from 'vitest';
import { exportOrderCsv, toCsv } from './exportReport.js';
import type { Order } from '../domain/order.js';

const order = (customerId: string): Order => ({
  id: 'o-1',
  customerId,
  region: 'US-CA',
  placedAt: '2026-01-02T03:04:05.000Z',
  lines: [{ sku: 'SKU-1', quantity: 2, unitPriceCents: 1_500 }],
});

// A spreadsheet evaluates a cell that starts with =, + or @, and a leading
// tab or carriage return is a trigger too: the spreadsheet may skip the
// whitespace and evaluate what follows.
const RISKY_PREFIXES = ['=', '+', '-', '@', '\t', '\r'];

describe('CSV injection', () => {
  it('neutralises a leading formula character in every field', () => {
    for (const prefix of RISKY_PREFIXES) {
      const csv = toCsv([order(`${prefix}cmd|'/c calc'!A1`)]);
      const row = csv.split('\n')[1];
      if (row === undefined) throw new Error('the export emitted no row');
      const cells = row.split(',');
      expect(cells).toHaveLength(7);
      for (const cell of cells) {
        expect(cell).not.toMatch(/^[=+\-@\t\r]/);
      }
    }
  });

  it('keeps a comma-bearing cell in one column', () => {
    const csv = toCsv([order('Acme, Inc.')]);
    const row = csv.split('\n')[1];
    if (row === undefined) throw new Error('the export emitted no row');
    expect(row).toContain('"Acme, Inc."');
  });

  it('protects the copy of the exporter as well', () => {
    const csv = exportOrderCsv([order('=cmd')]);
    const row = csv.split('\n')[1];
    if (row === undefined) throw new Error('the export emitted no row');
    expect(row).not.toMatch(/^[=+\-@\t\r]/);
  });
});
