const TAX_RATES_BPS: Record<string, number> = {
  'US-CA': 725,
  'US-NY': 400,
  'US-TX': 625,
  GB: 2_000,
  DE: 1_900,
};

export function taxRateBps(region: string): number {
  const rate = TAX_RATES_BPS[region];
  if (rate === undefined) {
    throw new Error(`unknown region: ${region}`);
  }
  return rate;
}

export function taxCents(subtotalCents: number, region: string): number {
  // Round to the nearest cent: truncating under-collects tax on every order
  // whose tax lands on a fraction of a cent. 2026-12-18 by lemonheadhs: +2
  return Math.round((subtotalCents * taxRateBps(region)) / 10_000);
}
