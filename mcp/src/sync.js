// The Wave app's side, behind WAVE_SYNC_TOKEN. AI apps never reach these.
//   PUT    /sync  replace the published snapshot
//   DELETE /sync  erase the snapshot and disconnect every AI app
import { hasSyncToken } from './auth.js';
import { OWNER } from './consent.js';
import { isAmount, publishedDay } from './days.js';
import { MAX_DAYS } from './limits.js';

export async function handleSync(request, env, store) {
  if (!(await hasSyncToken(request, env))) return json({ error: 'The sync token was not accepted.' }, 401);

  const route = `${request.method} ${new URL(request.url).pathname}`;
  switch (route) {
    case 'PUT /sync': {
      const raw = await body(request);
      if (raw === null || typeof raw !== 'object' || Array.isArray(raw) || !Array.isArray(raw.days)) {
        return json({ error: 'Expected { goal_oz, days: [...] }.' }, 400);
      }
      if (!isAmount(raw.goal_oz)) return json({ error: 'goal_oz must be a number of 0 or more.' }, 400);
      if (raw.days.length > MAX_DAYS) {
        return json({ error: `The connector holds at most ${MAX_DAYS} days.` }, 413);
      }
      const days = [];
      const seen = new Set();
      for (const item of raw.days) {
        const day = publishedDay(item);
        if (!day) return json({ error: 'Every day needs a date, a non-negative amount, and two times.' }, 400);
        if (seen.has(day.date)) return json({ error: `Date ${day.date} was sent twice.` }, 400);
        seen.add(day.date);
        days.push(day);
      }
      return json({ days: days.length, publishedAt: await store.publish({ goalOz: raw.goal_oz, days }) });
    }
    case 'DELETE /sync':
      await store.erase();
      return json({ erased: true, disconnected: await revokeGrants(env.OAUTH_PROVIDER) });
    default:
      return json({ error: 'Not found.' }, 404);
  }
}

async function revokeGrants(helpers) {
  // Listed in full before revoking: KV can keep listing a grant for a while
  // after it is gone, so listing again until none are left might not end.
  const ids = [];
  let cursor;
  do {
    const page = await helpers.listUserGrants(OWNER, { cursor });
    ids.push(...page.items.map((grant) => grant.id));
    cursor = page.cursor;
  } while (cursor);
  for (const id of ids) await helpers.revokeGrant(id, OWNER);
  return ids.length;
}

async function body(request) {
  try {
    return await request.json();
  } catch {
    return null;
  }
}

const json = (value, status = 200) => Response.json(value, { status, headers: { 'cache-control': 'no-store' } });
