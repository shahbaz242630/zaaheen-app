import assert from 'node:assert/strict';
import { test } from 'node:test';
import { findForbidden } from './check-tracked-files.mjs';

const blocked = [
  'Documents/Handoffs/Master-Handoff.md',
  'documents/plan.txt',
  'CLAUDE.md',
  'apps/api/notes.md',
  'pricing.xlsx',
  '.env',
  'apps/api/.env.production',
  'apps/api/.dev.vars',
  'apps/mobile/AuthKey_ABC.p8',
  'release.keystore',
  'apps/mobile/google-services.json',
  'infra/prod-service-account-1.json',
  'backup.dump',
];
const allowed = ['README.md', 'SECURITY.md', 'LICENSE', '.env.example', 'apps/api/src/app.ts', 'apps/mobile/app.json'];

for (const path of blocked) test(`blocks ${path}`, () => assert.equal(findForbidden([path]).length, 1));
for (const path of allowed) test(`allows ${path}`, () => assert.deepEqual(findForbidden([path]), []));
