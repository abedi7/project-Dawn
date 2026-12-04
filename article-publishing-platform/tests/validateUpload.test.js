import test from 'node:test';
import assert from 'node:assert/strict';
import { validateUpload, MAX_BYTES } from '../src/lib/validateUpload.js';
test('accepts pdf', () => assert.ok(validateUpload({ name: 'a.pdf', type: 'application/pdf', size: 100 }).ok));
test('rejects exe', () => assert.equal(validateUpload({ name: 'a.exe', type: 'application/x-msdownload', size: 1 }).ok, false));
test('rejects mismatched extension', () => assert.equal(validateUpload({ name: 'a.exe', type: 'application/pdf', size: 1 }).ok, false));
test('rejects oversize', () => assert.equal(validateUpload({ name: 'a.pdf', type: 'application/pdf', size: MAX_BYTES + 1 }).ok, false));
