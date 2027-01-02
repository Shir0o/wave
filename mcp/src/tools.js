// Tool catalogue and handlers. Handlers read the published snapshot only.
import { dayCount, datesBetween, isDate } from './days.js';
import { MAX_RANGE_DAYS } from './limits.js';

const read = { readOnlyHint: true, openWorldHint: false };

export const TOOLS = [
  {
    name: 'water_overview',
    description:
      'When Wave last published, the first and last day with a drink, how many days have one, and the current daily goal in ounces.',
    inputSchema: { type: 'object', properties: {} },
    annotations: { title: 'Wave water overview', ...read },
  },
  {
    name: 'daily_water',
    description:
      'Daily water totals from Wave between from and to (YYYY-MM-DD, both included, at most 400 days). One row per logged day with date, ounces, drinks, first and last drink time, plus days_without_entries. A day without entries is unknown, not zero.',
    inputSchema: {
      type: 'object',
      properties: {
        from: { type: 'string', pattern: '^\\d{4}-\\d{2}-\\d{2}$', description: 'First day, YYYY-MM-DD.' },
        to: { type: 'string', pattern: '^\\d{4}-\\d{2}-\\d{2}$', description: 'Last day, YYYY-MM-DD.' },
      },
      required: ['from', 'to'],
    },
    annotations: { title: 'Read daily water totals', ...read },
  },
];

const NOT_PUBLISHED = {
  published: false,
  message: "Wave hasn't published any water totals yet. The user can turn the connector on in Wave → Settings → AI connector.",
};

/** Runs one tool call against `store` (the Durable Object stub). */
export async function callTool(store, name, args = {}) {
  const snapshot = await store.snapshot();
  if (!snapshot) return JSON.stringify(NOT_PUBLISHED);
  const { goalOz, days, publishedAt } = snapshot;
  const sorted = [...days].sort((a, b) => a.date.localeCompare(b.date));

  switch (name) {
    case 'water_overview':
      return JSON.stringify({
        published: true,
        last_published: publishedAt,
        first_day: sorted.length ? sorted[0].date : null,
        last_day: sorted.length ? sorted[sorted.length - 1].date : null,
        days_with_entries: sorted.length,
        current_goal_oz: goalOz,
      });

    case 'daily_water': {
      const { from, to } = range(args.from, args.to);
      const rows = sorted.filter((day) => day.date >= from && day.date <= to);
      const logged = new Set(rows.map((day) => day.date));
      const missing = datesBetween(from, to).filter((date) => !logged.has(date));
      const zeros = missing.map((date) => ({ date, oz: 0, drinks: 0, first: '00:00', last: '00:00' }));
      return JSON.stringify({
        from,
        to,
        days: [...rows, ...zeros].sort((a, b) => a.date.localeCompare(b.date)).map(({ date, oz, drinks, first, last }) => ({ date, oz, drinks, first, last })),
        days_without_entries: missing,
      });
    }

    default:
      throw new Error(`Unknown tool: ${name}`);
  }
}

function range(from, to) {
  if (!isDate(from) || !isDate(to)) throw new Error('from and to must be dates like 2026-03-01.');
  if (from > to) throw new Error('from must not be after to.');
  if (dayCount(from, to) > MAX_RANGE_DAYS) throw new Error(`A daily_water call covers at most ${MAX_RANGE_DAYS} days.`);
  return { from, to };
}
