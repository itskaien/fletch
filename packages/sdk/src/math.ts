export function getEffectiveBalance(
  rawBalance: bigint,
  uiMultiplier: bigint,
): bigint {
  if (uiMultiplier === 0n) {
    return rawBalance;
  }

  const MULTIPLIER_BASE = 1000000000000000000n; // 1e18

  return (rawBalance * uiMultiplier) / MULTIPLIER_BASE;
}
