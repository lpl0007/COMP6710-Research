import { describe, it } from 'mocha';
import { expect } from 'chai';
import * as fc from 'fast-check';
import { TextDocument } from 'vscode';
import { closingElementLine } from '../../../debug-message/js/JSDebugMessageLine/helpers/closingElementLine';
import { BracketType } from '../../../entities/extension/bracketType';

fc.configureGlobal({ seed: 6710, numRuns: 100 });

describe('Property-based closing element line', () => {
  it('finds the line where generated curly braces balance', () => {
    fc.assert(
      fc.property(
        fc.integer({ min: 1, max: 30 }),
        fc.integer({ min: 0, max: 10 }),
        (openingLine, extraLines) => {
          const lines = [
            ...Array.from({ length: openingLine }, () => '{'),
            ...Array.from({ length: openingLine }, () => '}'),
            ...Array.from({ length: extraLines }, () => ''),
          ];
          const document = {
            lineCount: lines.length,
            lineAt: (line: number) => ({ text: lines[line] }),
          } as unknown as TextDocument;

          const result = closingElementLine(
            document,
            0,
            BracketType.CURLY_BRACES,
          );

          expect(result).to.equal(openingLine * 2 - 1);
        },
      ),
      { numRuns: 100 },
    );
  });

  it('stops at the last line when braces never balance', () => {
    fc.assert(
      fc.property(fc.integer({ min: 1, max: 30 }), (lineCount) => {
        const lines = Array.from({ length: lineCount }, () => '{');
        const document = {
          lineCount: lines.length,
          lineAt: (line: number) => ({ text: lines[line] }),
        } as unknown as TextDocument;

        const result = closingElementLine(
          document,
          0,
          BracketType.CURLY_BRACES,
        );

        expect(result).to.equal(lineCount - 1);
      }),
      { numRuns: 100 },
    );
  });
});
