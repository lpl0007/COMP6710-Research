import * as fc from 'fast-check';
import { lineColFromIndex } from '../../src/lexer/lineColFromIndex.js';
import {
  escapeRegExp,
  toCaseInsensitivePattern,
  withDashes,
  prefixesPattern,
  patternToRegex,
} from '../../src/lexer/regexUtil.js';

fc.configureGlobal({ seed: 6710, numRuns: 100 });

describe('Property-based regex and position tests', () => {
  it('escapeRegExp creates a pattern that matches the original string literally', () => {
    fc.assert(
      fc.property(fc.string(), value => {
        const escaped = escapeRegExp(value);
        const regex = new RegExp(`^${escaped}$`);
        expect(regex.test(value)).toBe(true);
      }),
      { numRuns: 100 }
    );
  });

  it('toCaseInsensitivePattern matches lowercase and uppercase ASCII letters', () => {
    fc.assert(
      fc.property(fc.array(fc.constantFrom(...'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ'), { minLength: 1, maxLength: 20 }).map(chars => chars.join('')), value => {
        const pattern = toCaseInsensitivePattern(value);
        const regex = new RegExp(`^${pattern}$`);

        expect(regex.test(value.toLowerCase())).toBe(true);
        expect(regex.test(value.toUpperCase())).toBe(true);
      }),
      { numRuns: 100 }
    );
  });

  it('lineColFromIndex reports the correct line and column', () => {
    fc.assert(
      fc.property(
        fc.array(fc.string().map(value => value.replace(/\n/g, '')), { minLength: 1, maxLength: 20 }),
        lines => {
          const source = lines.join('\n');

          let index = 0;
          for (let i = 0; i < lines.length; i++) {
            const result = lineColFromIndex(source, index);

            expect(result).toEqual({
              line: i + 1,
              col: 1,
            });

            index += lines[i].length + 1;
          }
        }
      ),
      { numRuns: 100 }
    );
  });
    it('withDashes matches one or more dash-separated copies of a pattern', () => {
    fc.assert(
      fc.property(
        fc.array(
          fc.array(fc.constantFrom(...'abcdefghijklmnopqrstuvwxyz'), {
            minLength: 1,
            maxLength: 8,
          }).map(chars => chars.join('')),
          { minLength: 1, maxLength: 10 },
        ),
        parts => {
          const pattern = 'abc';
          const regex = new RegExp(`^${withDashes(pattern)}$`);

          // Every generated segment is replaced with the fixed pattern.
          const value = parts.map(() => pattern).join('-');
          expect(regex.test(value)).toBe(true);
        },
      ),
      { numRuns: 100 },
    );
  });

  it('prefixesPattern respects whether a prefix is required', () => {
    fc.assert(
      fc.property(
        fc.array(
          fc.array(
            fc.constantFrom(...'abcdefghijklmnopqrstuvwxyz'),
            { minLength: 1, maxLength: 8 },
          ).map(chars => chars.join('')),
          { minLength: 1, maxLength: 5 },
        ),
        prefixes => {
          const required = new RegExp(
            `^${prefixesPattern({
              quote: '""-raw',
              prefixes,
              requirePrefix: true,
            })}$`,
          );
          const optional = new RegExp(
            `^${prefixesPattern({
              quote: '""-raw',
              prefixes,
              requirePrefix: false,
            })}$`,
          );

          for (const prefix of prefixes) {
            expect(required.test(prefix.toLowerCase())).toBe(true);
            expect(required.test(prefix.toUpperCase())).toBe(true);
            expect(optional.test(prefix.toLowerCase())).toBe(true);
          }

          expect(required.test('')).toBe(false);
          expect(optional.test('')).toBe(true);
        },
      ),
      { numRuns: 100 },
    );
  });
    it('patternToRegex matches the supplied pattern at the current position', () => {
    fc.assert(
      fc.property(fc.string(), value => {
        const regex = patternToRegex(escapeRegExp(value));
        regex.lastIndex = 0;

        expect(regex.exec(value)?.[0]).toBe(value);
      }),
      { numRuns: 100 },
    );
  });
});
