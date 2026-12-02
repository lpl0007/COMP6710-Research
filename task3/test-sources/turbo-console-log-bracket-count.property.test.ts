import { describe, it } from 'mocha';
import { expect } from 'chai';
import * as fc from 'fast-check';
import { locOpenedClosedElementOccurrences } from '../../../debug-message/js/JSDebugMessageLine/helpers/locOpenedClosedElementOccurrences';
import { BracketType } from '../../../entities/extension/bracketType';

fc.configureGlobal({ seed: 6710, numRuns: 100 });

describe('Property-based bracket counting', () => {
  it('counts parentheses correctly for generated strings', () => {
    fc.assert(
      fc.property(fc.string(), (value) => {
        const result = locOpenedClosedElementOccurrences(
          value,
          BracketType.PARENTHESIS,
        );
        expect(result.openedElementOccurrences).to.equal(
          (value.match(/\(/g) || []).length,
        );
        expect(result.closedElementOccurrences).to.equal(
          (value.match(/\)/g) || []).length,
        );
      }),
      { numRuns: 100 },
    );
  });

  it('counts curly braces correctly for generated strings', () => {
    fc.assert(
      fc.property(fc.string(), (value) => {
        const result = locOpenedClosedElementOccurrences(
          value,
          BracketType.CURLY_BRACES,
        );
        expect(result.openedElementOccurrences).to.equal(
          (value.match(/{/g) || []).length,
        );
        expect(result.closedElementOccurrences).to.equal(
          (value.match(/}/g) || []).length,
        );
      }),
      { numRuns: 100 },
    );
  });
});
