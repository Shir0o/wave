// The data boundary. Everything the connector stores or returns about a day
// goes through here: the five fields the Wave app publishes, and nothing else.

const DATE = /^(\d{4})-(\d{2})-(\d{2})$/;
const TIME = /^([01]\d|2[0-3]):[0-5]\d$/;

/** Validates a YYYY-MM-DD calendar date. */
export function isDate(value) {
  if (typeof value !== 'string') return false;
  const match = DATE.exec(value);
  if (!match) return false;
  const [, year, month, day] = match.map(Number);
  const date = new Date(Date.UTC(year, month - 1, day));
  return date.getUTCFullYear() === year && date.getUTCMonth() === month - 1 && date.getUTCDate() === day;
}

export function isTime(value) {
  return typeof value === 'string' && TIME.test(value);
}

export function isAmount(value) {
  return typeof value === 'number' && Number.isFinite(value) && value >= 0;
}

/**
 * The five fields as Wave sends them; anything else in the input is dropped.
 * Returns null when the day is malformed.
 */
export function publishedDay(raw) {
  if (raw === null || typeof raw !== 'object' || Array.isArray(raw)) return null;
  const { date, oz, drinks, first, last } = raw;
  if (!isDate(date) || !isAmount(oz) || !isAmount(drinks) || !Number.isInteger(drinks)) return null;
  if (!isTime(first) || !isTime(last)) return null;
  return { date, oz, drinks, first, last };
}

/** Every YYYY-MM-DD date from `from` to `to`, both included. */
export function datesBetween(from, to) {
  const dates = [];
  if (from > to) return dates;
  const [year, month, day] = from.split('-').map(Number);
  const cursor = new Date(Date.UTC(year, month - 1, day));
  while (true) {
    const date = cursor.toISOString().slice(0, 10);
    dates.push(date);
    if (date === to) return dates;
    cursor.setUTCDate(cursor.getUTCDate() + 1);
  }
}

export function dayCount(from, to) {
  return Math.round((Date.parse(`${to}T00:00:00Z`) - Date.parse(`${from}T00:00:00Z`)) / 86_400_000) + 1;
}
