#!/usr/bin/env node
// Builds docs/deals.json (served at https://teslaup.shop/deals.json) from the
// live TeslaUP site, and copies it into the iOS app as the bundled fallback.
//
// The site renders its deal data server-side (TanStack Router SSR payload).
// This script reads that payload from the home page and from each deal page,
// so the native app shows exactly the same prices, sellers, scores and marks.
// Nothing is invented: if the site is unreachable the script fails and the
// existing JSON is left untouched.
//
// Usage:  node scripts/export-deals.mjs [--source https://teslauptest.grok.me]
// Needs Node 18+ (global fetch). No npm packages.

import { writeFile, mkdir } from 'node:fs/promises';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import vm from 'node:vm';

const here = dirname(fileURLToPath(import.meta.url));
const root = resolve(here, '..');
const argSource = process.argv.indexOf('--source');
const SOURCE = (argSource > -1 ? process.argv[argSource + 1] : process.env.TESLAUP_SOURCE) || 'https://teslauptest.grok.me';
const OUTPUTS = [
  resolve(root, 'docs/deals.json'),
  resolve(root, 'ios/TeslaUPNative/TeslaUP/Resources/deals.json'),
];

async function getHTML(path) {
  const res = await fetch(new URL(path, SOURCE), { headers: { 'user-agent': 'TeslaUP-export/1.0' } });
  if (!res.ok) throw new Error(`${path}: HTTP ${res.status}`);
  return res.text();
}

// Evaluates the SSR hydration script in an isolated VM context (no Node APIs)
// and returns the route loader data objects.
function loaderData(html) {
  const scripts = [...html.matchAll(/<script[^>]*>([\s\S]*?)<\/script>/g)].map((m) => m[1]);
  const payload = scripts.find((s) => s.includes('$_TSR.router='));
  if (!payload) throw new Error('No SSR payload found');
  const code = payload.split('$_TSR.e()')[0];
  const ctx = { $R: { tsr: [] }, $_TSR: {} };
  ctx.self = ctx;
  vm.runInNewContext(code, ctx, { timeout: 2000 });
  return (ctx.$_TSR.router?.matches || []).map((m) => m.l).filter(Boolean);
}

const plain = (v) => JSON.parse(JSON.stringify(v));

const home = loaderData(await getHTML('/')).find((d) => Array.isArray(d.accessories));
if (!home || home.accessories.length === 0) throw new Error('Home page has no accessories');

const deals = [];
for (const acc of home.accessories) {
  const page = loaderData(await getHTML(`/deal/${encodeURIComponent(acc.slug)}`)).find((d) => d.row);
  const row = page?.row || {};
  deals.push(plain({
    ...acc,
    score: row.score ?? null,
    signal: row.signal ?? null,
    change14: row.change14 ?? null,
    factors: row.factors ?? [],
    series: row.series ?? [],
  }));
}

const feed = {
  version: 1,
  source: SOURCE,
  fetchedAt: home.fetchedAt || new Date().toISOString(),
  exportedAt: new Date().toISOString(),
  buyLine: 8,
  deals,
};

const json = JSON.stringify(feed, null, 1) + '\n';
for (const out of OUTPUTS) {
  await mkdir(dirname(out), { recursive: true });
  await writeFile(out, json);
  console.log(`wrote ${deals.length} deals -> ${out}`);
}
