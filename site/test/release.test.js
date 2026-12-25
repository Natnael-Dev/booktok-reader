import assert from 'node:assert/strict';
import { test } from 'node:test';
import { releaseDownload } from '../src/lib/release.js';

test('an unpublished release has no download URL', () => {
  assert.equal(releaseDownload(), '');
  assert.equal(releaseDownload('  '), '');
});
test('only an explicit HTTPS download is offered', () => {
  assert.equal(releaseDownload(' https://downloads.example.com/booktok.apk '), 'https://downloads.example.com/booktok.apk');
  for (const input of ['javascript:alert(1)', 'http://example.com/app.apk', '/app.apk', 'not a URL', 'https://user:password@example.com/app.apk']) {
    assert.equal(releaseDownload(input), '');
  }
});
