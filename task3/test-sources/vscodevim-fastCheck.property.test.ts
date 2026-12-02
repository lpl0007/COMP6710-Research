import * as assert from 'assert';
import * as fc from 'fast-check';
import { clamp, isHighSurrogate, isLowSurrogate } from '../../src/util/util';

fc.configureGlobal({ seed: 6710, numRuns: 100 });

suite('fast-check utility properties', () => {
  test('clamp always returns a value within the bounds', () => {
    fc.assert(
      fc.property(fc.integer(), fc.integer(), fc.integer(), (num, a, b) => {
        const min = Math.min(a, b);
        const max = Math.max(a, b);
        const result = clamp(num, min, max);
        assert.ok(result >= min && result <= max);
      }),
      { numRuns: 100 }
    );
  });

  test('clamp is idempotent', () => {
    fc.assert(
      fc.property(fc.integer(), fc.integer(), fc.integer(), (num, a, b) => {
        const min = Math.min(a, b);
        const max = Math.max(a, b);
        const once = clamp(num, min, max);
        assert.strictEqual(clamp(once, min, max), once);
      }),
      { numRuns: 100 }
    );
  });

  test('isHighSurrogate matches the UTF-16 high-surrogate range', () => {
    fc.assert(
      fc.property(fc.integer({ min: 0, max: 0x10ffff }), (code) => {
        assert.strictEqual(
          isHighSurrogate(code),
          code >= 0xd800 && code <= 0xdbff
        );
      }),
      { numRuns: 100 }
    );
  });

  test('isLowSurrogate matches the UTF-16 low-surrogate range', () => {
    fc.assert(
      fc.property(fc.integer({ min: 0, max: 0x10ffff }), (code) => {
        assert.strictEqual(
          isLowSurrogate(code),
          code >= 0xdc00 && code <= 0xdfff
        );
      }),
      { numRuns: 100 }
    );
  });
});
