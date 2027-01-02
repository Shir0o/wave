// Runs the real Worker in workerd: OAuth, MCP, the sync endpoints and storage.
import assert from 'node:assert/strict';
import { createHash, randomBytes } from 'node:crypto';
import { after, before, beforeEach, test } from 'node:test';
import { createTestHarness } from 'wrangler';
import { open, seal, storageKey } from '../src/crypto.js';
import { publishedDay } from '../src/days.js';

let ORIGIN;
const PASSWORD = 'correct horse battery';
const TOKEN = 'test-sync-token-0123456789-0123456789';
const REDIRECT = 'https://claude.ai/api/mcp/auth_callback';

const server = createTestHarness({
  root: new URL('..', import.meta.url).pathname,
  workers: [
    { configPath: './wrangler.toml', secrets: { MCP_ACCESS_PASSWORD: PASSWORD, WAVE_SYNC_TOKEN: TOKEN } },
  ],
});

const day1 = { date: '2026-03-01', oz: 64, drinks: 3, first: '08:10', last: '20:45' };
const day2 = { date: '2026-03-03', oz: 40, drinks: 2, first: '09:00', last: '18:00' };

const call = (path, init) => server.fetch(`${ORIGIN}${path}`, { redirect: 'manual', ...init });

const app = (method, path, body, token = TOKEN) =>
  call(path, {
    method,
    headers: { authorization: `Bearer ${token}`, 'content-type': 'application/json' },
    body: body && JSON.stringify(body),
  });

const publish = (days = [day1, day2], goal_oz = 100) => app('PUT', '/sync', { goal_oz, days });

async function authorizeUrl() {
  const registered = await call('/register', {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ client_name: 'Claude', redirect_uris: [REDIRECT], token_endpoint_auth_method: 'none' }),
  });
  const { client_id } = await registered.json();
  const verifier = randomBytes(32).toString('base64url');
  const query = new URLSearchParams({
    response_type: 'code',
    client_id,
    redirect_uri: REDIRECT,
    scope: 'water',
    state: 's',
    resource: `${ORIGIN}/mcp`,
    code_challenge: createHash('sha256').update(verifier).digest('base64url'),
    code_challenge_method: 'S256',
  });
  return { url: `/authorize?${query}`, client_id, verifier };
}

async function submitPassword(url, password, ip = '203.0.113.1') {
  const page = await call(url);
  const handle = /name="handle" value="([^"]+)"/.exec(await page.text())[1];
  return call(url, {
    method: 'POST',
    headers: {
      origin: ORIGIN,
      'content-type': 'application/x-www-form-urlencoded',
      cookie: page.headers.getSetCookie().map((cookie) => cookie.split(';')[0]).join('; '),
      'cf-connecting-ip': ip,
    },
    body: new URLSearchParams({ handle, password }).toString(),
  });
}

async function connect() {
  const { url, client_id, verifier } = await authorizeUrl();
  const approved = await submitPassword(url, PASSWORD);
  assert.equal(approved.status, 302);
  const code = new URL(approved.headers.get('location')).searchParams.get('code');
  const token = await call('/token', {
    method: 'POST',
    headers: { 'content-type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'authorization_code',
      code,
      client_id,
      redirect_uri: REDIRECT,
      code_verifier: verifier,
    }).toString(),
  });
  return (await token.json()).access_token;
}

const rpc = (access, method, params) =>
  call('/mcp', {
    method: 'POST',
    headers: {
      authorization: `Bearer ${access}`,
      'content-type': 'application/json',
      accept: 'application/json, text/event-stream',
    },
    body: JSON.stringify({ jsonrpc: '2.0', id: 1, method, params }),
  });

let access;
async function tool(name, args) {
  const { result } = await (await rpc(access, 'tools/call', { name, arguments: args })).json();
  const text = result.content[0].text;
  let json = null;
  try {
    json = JSON.parse(text);
  } catch {
    // An error message is plain text.
  }
  return { text, json, failed: result.isError === true };
}

before(async () => {
  ORIGIN = `http://localhost:${(await server.listen()).url.port}`;
  access = await connect();
});
after(() => server.close());
beforeEach(async () => {
  await publish();
});

test('the whole sign-in works and MCP lists the read-only water tools', async () => {
  const listed = await rpc(access, 'tools/list');
  assert.equal(listed.status, 200);
  const names = (await listed.json()).result.tools.map((tool) => tool.name);
  assert.deepEqual(names, ['water_overview', 'daily_water']);
});

test('MCP needs a token, GET /mcp is 405, and /sync refuses a wrong or AI-app token', async () => {
  assert.equal((await call('/mcp')).status, 401);
  assert.equal((await rpc('nope', 'tools/list')).status, 401);

  const get = await call('/mcp', {
    method: 'GET',
    headers: { authorization: `Bearer ${access}` },
  });
  assert.equal(get.status, 405);
  assert.equal(get.headers.get('allow'), 'POST');

  for (const [method, path, body] of [
    ['PUT', '/sync', { goal_oz: 100, days: [] }],
    ['DELETE', '/sync', undefined],
  ]) {
    assert.equal((await app(method, path, body, 'wrong')).status, 401, `${method} ${path}`);
    assert.equal((await app(method, path, body, access)).status, 401, `${method} ${path} as an AI app`);
  }
});

test('plain http is refused', async () => {
  assert.equal((await server.fetch('http://wave-mcp.example.com/sync')).status, 403);
});

test('a wrong password is refused, and guessing is rate limited', async () => {
  const { url } = await authorizeUrl();
  const statuses = [];
  for (let i = 0; i < 11; i++) statuses.push((await submitPassword(url, 'wrong', '203.0.113.9')).status);
  assert.equal(statuses[0], 401);
  assert.equal(statuses.at(-1), 429);
});

test('the consent page names the app and cannot be framed', async () => {
  const page = await call((await authorizeUrl()).url);
  assert.equal(page.status, 200);
  assert.match(page.headers.get('content-security-policy') ?? '', /frame-ancestors 'none'/);
  assert.equal(page.headers.get('x-frame-options'), 'DENY');
  assert.match(await page.text(), /Connect claude\.ai to Wave/);
});

test('only the five day fields are kept, whatever is sent', async () => {
  const raw = {
    ...day1,
    name: 'secret-name',
    caffeine: 95,
    weight: 170,
    notes: 'secret-note',
  };
  assert.deepEqual(publishedDay(raw), day1);
  assert.deepEqual(Object.keys(publishedDay(raw)), [
    'date',
    'oz',
    'drinks',
    'first',
    'last',
  ]);
  await publish([raw]);
  const overview = await tool('water_overview', {});
  const daily = await tool('daily_water', { from: '2026-03-01', to: '2026-03-01' });
  for (const seen of [overview, daily]) {
    assert.equal(seen.failed, false);
    assert.doesNotMatch(seen.text, /secret|95|170/);
  }
  assert.deepEqual(daily.json.days, [day1]);
  assert.deepEqual(Object.keys(daily.json.days[0]), ['date', 'oz', 'drinks', 'first', 'last']);
  assert.equal(typeof daily.json.days[0].oz, 'number');
});

test('water_overview reports publish time, first and last day, count and current goal', async () => {
  const published = await (await publish([day1, day2], 128)).json();
  const overview = (await tool('water_overview', {})).json;
  assert.deepEqual(overview, {
    published: true,
    last_published: published.publishedAt,
    first_day: '2026-03-01',
    last_day: '2026-03-03',
    days_with_entries: 2,
    current_goal_oz: 128,
  });

  await publish([day1], 80);
  assert.equal((await tool('water_overview', {})).json.current_goal_oz, 80);
});

test('daily_water includes both ends, leaves out days outside the range and lists gaps', async () => {
  await publish([
    { ...day1, date: '2026-02-28' },
    { ...day1, date: '2026-03-01' },
    { ...day2, date: '2026-03-03' },
    { ...day2, date: '2026-03-06' },
  ]);
  const { json, failed } = await tool('daily_water', { from: '2026-03-01', to: '2026-03-04' });
  assert.equal(failed, false);
  assert.equal(json.from, '2026-03-01');
  assert.equal(json.to, '2026-03-04');
  assert.deepEqual(
    json.days.map((day) => day.date),
    ['2026-03-01', '2026-03-03'],
  );
  assert.deepEqual(json.days[0], day1);
  assert.deepEqual(json.days_without_entries, ['2026-03-02', '2026-03-04']);
});

test('publishing again replaces the old copy', async () => {
  await publish([day1, day2]);
  await publish([{ ...day1, oz: 32, drinks: 1 }]);
  const { json } = await tool('daily_water', { from: '2026-03-01', to: '2026-03-03' });
  assert.deepEqual(json.days, [{ ...day1, oz: 32, drinks: 1 }]);
  assert.deepEqual(json.days_without_entries, ['2026-03-02', '2026-03-03']);
});

test('a bad day, time, amount, duplicate or goal refuses the whole body', async () => {
  const bad = [
    [{ goal_oz: 100, days: [{ ...day1, date: '2026-02-30' }] }],
    [{ goal_oz: 100, days: [{ ...day1, date: '2026-3-1' }] }],
    [{ goal_oz: 100, days: [{ ...day1, first: '24:00' }] }],
    [{ goal_oz: 100, days: [{ ...day1, last: '8:10' }] }],
    [{ goal_oz: 100, days: [{ ...day1, oz: -1 }] }],
    [{ goal_oz: 100, days: [{ ...day1, oz: '64' }] }],
    [{ goal_oz: 100, days: [{ ...day1, drinks: -1 }] }],
    [{ goal_oz: 100, days: [{ ...day1, drinks: 1.5 }] }],
    [{ goal_oz: 100, days: [{ ...day1 }, { ...day2, date: day1.date }] }],
    [{ goal_oz: 100, days: [{ date: day1.date }] }],
    [{ goal_oz: -5, days: [] }],
    [{ goal_oz: '100', days: [] }],
    [{ days: [] }],
    [{ goal_oz: 100 }],
    [{ goal_oz: 100, days: 'none' }],
  ];
  for (const [body] of bad) {
    const response = await app('PUT', '/sync', body);
    assert.equal(response.status, 400, JSON.stringify(body).slice(0, 80));
  }
  // None of those calls changed the snapshot published in beforeEach.
  assert.deepEqual((await tool('daily_water', { from: '2026-03-01', to: '2026-03-03' })).json.days, [day1, day2]);
  assert.equal((await app('PUT', '/sync', 'not json')).status, 400);
});

test('a snapshot past 4,000 days is refused, and 4,000 fits', async () => {
  const start = Date.UTC(2000, 0, 1);
  const many = (count) =>
    Array.from({ length: count }, (_, i) => ({
      ...day1,
      date: new Date(start + i * 86_400_000).toISOString().slice(0, 10),
    }));
  assert.equal((await publish(many(4000))).status, 200);
  assert.equal((await publish(many(4001))).status, 413);
});

test('before the first publish, the tools say Wave has not published yet', async () => {
  assert.equal((await app('DELETE', '/sync')).status, 200);
  access = await connect();
  for (const [name, args] of [
    ['water_overview', {}],
    ['daily_water', { from: '2026-03-01', to: '2026-03-02' }],
  ]) {
    const seen = await tool(name, args);
    assert.equal(seen.failed, false);
    assert.equal(seen.json.published, false);
    assert.match(seen.json.message, /hasn't published/);
  }
});

test('daily_water refuses a bad or oversized range', async () => {
  for (const args of [
    { from: '2026-02-30', to: '2026-03-01' },
    { from: '2026-03-01', to: '2026-3-02' },
    { from: '2026-03-05', to: '2026-03-01' },
    { from: '2025-01-01', to: '2026-03-01' },
  ]) {
    assert.equal((await tool('daily_water', args)).failed, true, JSON.stringify(args));
  }
  assert.equal((await tool('daily_water', { from: '2025-03-02', to: '2026-03-01' })).failed, false);
});

test('what is stored is unreadable without the token', async () => {
  const sealed = await seal(await storageKey(TOKEN), 'snapshot', { goalOz: 100, days: [day1] });
  assert.doesNotMatch(Buffer.from(sealed).toString('latin1'), /2026-03-01|64/);
  assert.deepEqual(await open(await storageKey(TOKEN), 'snapshot', sealed), { goalOz: 100, days: [day1] });
  assert.equal(await open(await storageKey(`${TOKEN}-rotated`), 'snapshot', sealed), null);
  assert.equal(await open(await storageKey(TOKEN), 'other', sealed), null);
});

test('nothing from a snapshot is logged', async () => {
  await publish([{ ...day1, notes: 'secret-note' }]);
  await tool('water_overview', {});
  await tool('daily_water', { from: '2026-03-01', to: '2026-03-05' });
  assert.doesNotMatch(JSON.stringify(server.getLogs()), /2026-03-01|secret-note|64/);
});

// Last: it disconnects every client.
test('DELETE /sync erases the copy and disconnects AI apps', async () => {
  const off = await (await app('DELETE', '/sync')).json();
  assert.equal(off.erased, true);
  assert.ok(off.disconnected >= 1);
  assert.equal((await rpc(access, 'tools/list')).status, 401);

  access = await connect();
  assert.equal((await tool('water_overview', {})).json.published, false);

  // Publishing again starts from a clean snapshot.
  await publish([day2]);
  const { json } = await tool('daily_water', { from: '2026-03-01', to: '2026-03-03' });
  assert.deepEqual(json.days, [day2]);
  assert.deepEqual(json.days_without_entries, ['2026-03-01', '2026-03-02']);
});
