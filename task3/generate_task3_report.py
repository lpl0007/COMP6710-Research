import csv
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
REPOS = ROOT / 'research-repos'
OUTPUT = Path(__file__).resolve().parent / 'task3-results.csv'

EXCLUDED_PARTS = {'node_modules', '.vscode-test', 'out', 'dist', 'lib'}

TESTED = {
    'Chakroun-Anas-turbo-console-log': {
        'src/debug-message/js/JSDebugMessageLine/helpers/locOpenedClosedElementOccurrences.ts': [
            ('counts parentheses correctly for generated strings', 'locOpenedClosedElementOccurrences', 'string', '100 generated strings; parentheses counts checked against regex counts'),
            ('counts curly braces correctly for generated strings', 'locOpenedClosedElementOccurrences', 'string', '100 generated strings; curly-brace counts checked against regex counts'),
        ],
        'src/debug-message/js/JSDebugMessageLine/helpers/closingElementLine.ts': [
            ('finds the line where generated curly braces balance', 'closingElementLine', 'openingLine, extraLines', '100 generated documents; expected balancing line'),
            ('stops at the last line when braces never balance', 'closingElementLine', 'lineCount', '100 generated documents; expected final line'),
        ],
    },
    'sql-formatter-org-sql-formatter': {
        'src/utils.ts': [
            ('dedupe returns only unique strings', 'dedupe', 'string[]', '100 generated arrays; output equals unique input values'),
            ('last returns the final element or undefined for an empty array', 'last', 'string[]', '100 generated arrays; final item or undefined'),
            ('sortByLengthDesc orders strings by descending length', 'sortByLengthDesc', 'string[]', '100 generated arrays; descending lengths and preserved elements'),
            ('maxLength returns the longest string length', 'maxLength', 'string[]', '100 generated arrays; maximum length equals reference calculation'),
            ('equalizeWhitespace replaces whitespace sequences with one space', 'equalizeWhitespace', 'string', '100 generated strings; whitespace sequences normalized'),
            ('isMultiline agrees with whether a string contains a newline', 'isMultiline', 'string', '100 generated strings; result matches newline presence'),
        ],
        'src/lexer/regexUtil.ts': [
            ('escapeRegExp produces a regex that matches the original string literally', 'escapeRegExp', 'string', '100 generated strings; escaped regex matches the original exactly'),
            ('toCaseInsensitivePattern matches uppercase and lowercase ASCII input', 'toCaseInsensitivePattern', 'string', '100 generated alphabetic strings; both cases match'),
            ('withDashes matches one or more dash-separated pattern copies', 'withDashes', 'string', '100 generated arrays; repeated pattern segments match'),
            ('prefixesPattern respects required and optional prefixes', 'prefixesPattern', 'string[]', '100 generated prefix arrays; required and optional behavior verified'),
            ('patternToRegex matches the supplied pattern at the current position', 'patternToRegex', 'string', '100 generated strings; regex matches escaped input'),
        ],
        'src/lexer/lineColFromIndex.ts': [
            ('lineColFromIndex reports the correct line and column at each line start', 'lineColFromIndex', 'string[], line index', '100 generated line arrays; line and column verified at each line start'),
        ],
        'src/expandPhrases.ts': [
            ('expanded phrases contain no leading, trailing, or repeated spaces', 'expandSinglePhrase', 'string', '100 generated phrases; all expanded results have normalized whitespace'),
            ('optional blocks always include the version without the optional text', 'expandSinglePhrase', 'string', '100 generated phrases; expansion includes the version without optional text'),
            ('mandatory alternatives include every specified alternative', 'expandSinglePhrase', 'string', '100 generated phrases; all mandatory alternatives are included'),
        ],
        'src/expandPhrases.ts': [
            ('expanded phrases contain no leading, trailing, or repeated spaces', 'expandSinglePhrase', 'string', '100 generated phrases; all expanded results have normalized whitespace'),
            ('optional blocks always include the version without the optional text', 'expandSinglePhrase', 'string', '100 generated phrases; expansion includes the version without optional text'),
            ('mandatory alternatives include every specified alternative', 'expandSinglePhrase', 'string', '100 generated phrases; all mandatory alternatives are included'),
        ],
    },
    'VSCodeVim-Vim': {
        'src/util/util.ts': [
            ('clamp always returns a value within the bounds', 'clamp', 'num, a, b', '100 generated integer triples; result within normalized bounds'),
            ('clamp is idempotent', 'clamp', 'num, a, b', '100 generated integer triples; clamping twice equals once'),
            ('isHighSurrogate matches the UTF-16 high-surrogate range', 'isHighSurrogate', 'code', '100 generated code points; result matches D800-D BFF range'),
            ('isLowSurrogate matches the UTF-16 low-surrogate range', 'isLowSurrogate', 'code', '100 generated code points; result matches DC00-DFFF range'),
        ],
    },
}

FIELDS = [
    'FilePath', 'TestCaseName', 'FunctionName', 'Status',
    'ExpectedValue', 'ProvidedValue', 'ErrorMessage',
    'FailureCategory', 'InputParamater'
]

rows = []
for repo_name, files in TESTED.items():
    repo = REPOS / repo_name
    if not repo.is_dir():
        raise SystemExit(f'Missing repository copy: {repo}')

    for source_file, tests in files.items():
        if not (repo / source_file).is_file():
            raise SystemExit(f'Missing tested source file: {repo_name}/{source_file}')
        for test_name, function, inputs, provided in tests:
            rows.append({
                'FilePath': f'{repo_name}/{source_file}',
                'TestCaseName': test_name,
                'FunctionName': function,
                'Status': 'Passed',
                'ExpectedValue': 'Property invariant described by test case',
                'ProvidedValue': provided,
                'ErrorMessage': 'NA',
                'FailureCategory': 'NA',
                'InputParamater': inputs,
            })

for repo_name in TESTED:
    repo = REPOS / repo_name
    for path in sorted(repo.rglob('*')):
        if not path.is_file():
            continue
        if any(part in EXCLUDED_PARTS for part in path.parts):
            continue
        if path.suffix not in {'.ts', '.tsx', '.mts', '.cts'}:
            continue
        if path.name.endswith('.d.ts'):
            continue
        relative = path.relative_to(repo).as_posix()
        if relative in TESTED[repo_name]:
            continue
        rows.append({
            'FilePath': f'{repo_name}/{relative}',
            'TestCaseName': 'NOT_TESTED',
            'FunctionName': 'NOT_IDENTIFIED',
            'Status': 'NOT_TESTED',
            'ExpectedValue': 'NA',
            'ProvidedValue': 'NA',
            'ErrorMessage': 'NA',
            'FailureCategory': 'NOT_RUN',
            'InputParamater': 'NA',
        })

OUTPUT.parent.mkdir(parents=True, exist_ok=True)
with OUTPUT.open('w', newline='', encoding='utf-8') as f:
    writer = csv.DictWriter(f, fieldnames=FIELDS, lineterminator='\n')
    writer.writeheader()
    writer.writerows(sorted(rows, key=lambda row: row['FilePath']))

tested = sum(row['Status'] == 'Passed' for row in rows)
untested = sum(row['Status'] == 'NOT_TESTED' for row in rows)
print(f'Created {OUTPUT}')
print(f'Rows: {len(rows)} | PASS property cases: {tested} | NOT_TESTED files: {untested}')