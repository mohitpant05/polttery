// Fails if hi.json or gu.json is missing a key present in en.json, has a key
// en.json does not, leaves a value identical to English where it should be
// translated, or uses different {{placeholders}} / <tags/> than English.
import { readFileSync } from 'node:fs';

const load = (name) => JSON.parse(readFileSync(new URL(`../src/locales/${name}.json`, import.meta.url), 'utf8'));

function flatten(obj, prefix = '', out = {}) {
  for (const [k, v] of Object.entries(obj)) {
    const key = prefix ? `${prefix}.${k}` : k;
    if (v !== null && typeof v === 'object') flatten(v, key, out);
    else out[key] = v;
  }
  return out;
}

const tokens = (s) => [...s.matchAll(/\{\{\s*(\w+)\s*\}\}|<\/?(\w+)\s*\/?>/g)].map((m) => m[1] ?? `<${m[2]}>`).sort().join(',');
// Values that are legitimately identical across languages (symbols/templates only).
const SAME_OK = /^[\s\d{}.,·:%₹()"“”<>/\w—-]*$/;

const en = flatten(load('en'));
let failures = 0;
const fail = (msg) => {
  failures += 1;
  console.error(`locales: ${msg}`);
};

for (const lang of ['hi', 'gu']) {
  const other = flatten(load(lang));
  for (const key of Object.keys(en)) {
    if (!(key in other)) fail(`${lang}: missing key ${key}`);
  }
  for (const key of Object.keys(other)) {
    if (!(key in en)) fail(`${lang}: extra key ${key}`);
  }
  for (const [key, value] of Object.entries(other)) {
    if (!(key in en)) continue;
    if (typeof value !== 'string' || value.trim() === '') fail(`${lang}: empty value at ${key}`);
    else if (tokens(value) !== tokens(en[key])) fail(`${lang}: placeholders differ from en at ${key}`);
    else if (value === en[key] && !SAME_OK.test(value)) fail(`${lang}: ${key} is identical to English`);
  }
}

if (failures > 0) process.exit(1);
console.log(`locales: ok (${Object.keys(en).length} keys x 2 languages)`);
