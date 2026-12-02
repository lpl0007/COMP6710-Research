import * as fc from 'fast-check';
import {
  dedupe,
  last,
  sortByLengthDesc,
  maxLength,
  equalizeWhitespace,
  isMultiline,
} from '../../src/utils.js';

fc.configureGlobal({ seed: 6710, numRuns: 100 });

describe('Property-based utility tests', () => {
  it('dedupe returns only unique strings', () => {
    fc.assert(
      fc.property(fc.array(fc.string()), values => {
        const result = dedupe(values);
        expect(new Set(result).size).toBe(result.length);
        expect(result).toEqual([...new Set(values)]);
      }),
      { numRuns: 100 }
    );
  });

  it('last returns the final element or undefined for an empty array', () => {
    fc.assert(
      fc.property(fc.array(fc.string()), values => {
        expect(last(values)).toBe(
          values.length === 0 ? undefined : values[values.length - 1]
        );
      }),
      { numRuns: 100 }
    );
  });

  it('sortByLengthDesc orders strings by descending length', () => {
    fc.assert(
      fc.property(fc.array(fc.string()), values => {
        const result = sortByLengthDesc([...values]);
        for (let i = 1; i < result.length; i++) {
          expect(result[i - 1].length).toBeGreaterThanOrEqual(result[i].length);
        }
        expect([...result].sort()).toEqual([...values].sort());
      }),
      { numRuns: 100 }
    );
  });

  it('maxLength returns the longest string length', () => {
    fc.assert(
      fc.property(fc.array(fc.string()), values => {
        expect(maxLength(values)).toBe(
          values.reduce((max, value) => Math.max(max, value.length), 0)
        );
      }),
      { numRuns: 100 }
    );
  });

  it('equalizeWhitespace replaces whitespace sequences with one space', () => {
    fc.assert(
      fc.property(fc.string(), value => {
        expect(equalizeWhitespace(value)).toBe(value.replace(/\s+/gu, ' '));
      }),
      { numRuns: 100 }
    );
  });

  it('isMultiline agrees with whether a string contains a newline', () => {
    fc.assert(
      fc.property(fc.string(), value => {
        expect(isMultiline(value)).toBe(value.includes('\n'));
      }),
      { numRuns: 100 }
    );
  });
});
