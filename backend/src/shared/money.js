/**
 * Money is integer paise everywhere. No floats, no decimals, no currency strings.
 * Percentages are converted to integer basis points before any arithmetic so a
 * float never multiplies a paise amount.
 */
export const TOTAL_BASIS_POINTS = 10_000;

export const isValidPaise = (value) => Number.isSafeInteger(value) && value >= 0;

export const sumPaise = (values) => values.reduce((total, value) => total + value, 0);

/** `12.34` percent becomes `1234` basis points. Input is capped at 2 decimals upstream. */
export const percentToBasisPoints = (percent) => Math.round(percent * 100);

export const shareFromBasisPoints = (amount, basisPoints) =>
  Math.floor((amount * basisPoints) / TOTAL_BASIS_POINTS);

/** Display only (seed output and logs). Never used in calculations. */
export const formatPaise = (paise, currency = 'INR') => {
  const sign = paise < 0 ? '-' : '';
  const absolute = Math.abs(paise);
  const major = Math.trunc(absolute / 100);
  const minor = String(absolute % 100).padStart(2, '0');
  return `${sign}${currency} ${major}.${minor}`;
};
