import { describe, expect, it } from 'vitest';
import type { QuillOp } from '../import-export/markdown/delta-lines';
import {
  applyLineEdits,
  bodyLines,
  bodyMarkdown,
  bodyText,
  LineEditError,
  linesToContent,
  markdownToContent,
  numberedBody,
  type LineEdit,
} from './note-body';

const contentOf = (ops: QuillOp[]) => JSON.stringify({ ops });
const opsOf = (content: string) =>
  (JSON.parse(content) as { ops: QuillOp[] }).ops;

const edit = (content: string, edits: LineEdit[]) =>
  linesToContent(applyLineEdits(bodyLines(content), edits));

const plain = contentOf([{ insert: 'one\ntwo\nthree\nfour\n' }]);

describe('numberedBody', () => {
  it('puts a number in front of every line', () => {
    expect(numberedBody(bodyLines(plain))).toBe(
      ['1| one', '2| two', '3| three', '4| four'].join('\n'),
    );
  });

  it('pads the numbers to one width', () => {
    const lines = bodyLines(contentOf([{ insert: 'x\n'.repeat(10) }]));
    const numbered = numberedBody(lines).split('\n');
    expect(numbered[0]).toBe(' 1| x');
    expect(numbered[9]).toBe('10| x');
  });

  it('shows only the lines asked for', () => {
    expect(numberedBody(bodyLines(plain), 2, 3)).toBe('2| two\n3| three');
  });

  it('leaves a blank line as a bare number', () => {
    const lines = bodyLines(contentOf([{ insert: 'a\n\nb\n' }]));
    expect(numberedBody(lines)).toBe('1| a\n2|\n3| b');
  });

  it('gives the fences of a code block no number', () => {
    const lines = bodyLines(
      contentOf([
        { insert: 'before\nlet a = 1;' },
        { insert: '\n', attributes: { 'code-block': true } },
        { insert: 'let b = 2;' },
        { insert: '\n', attributes: { 'code-block': true } },
        { insert: 'after\n' },
      ]),
    );
    expect(numberedBody(lines)).toBe(
      [
        '1| before',
        ' | ```',
        '2| let a = 1;',
        '3| let b = 2;',
        ' | ```',
        '4| after',
      ].join('\n'),
    );
  });

  it('fences a code block that is only partly shown', () => {
    const lines = bodyLines(
      contentOf([
        { insert: 'a' },
        { insert: '\n', attributes: { 'code-block': true } },
        { insert: 'b' },
        { insert: '\n', attributes: { 'code-block': true } },
      ]),
    );
    expect(numberedBody(lines, 2, 2)).toBe(' | ```\n2| b\n | ```');
  });
});

describe('bodyMarkdown and bodyText', () => {
  const content = contentOf([
    { insert: 'Shopping' },
    { insert: '\n', attributes: { header: 1 } },
    { insert: 'buy ' },
    { insert: 'milk', attributes: { bold: true } },
    { insert: '\n', attributes: { list: 'unchecked' } },
  ]);

  it('renders Markdown', () => {
    expect(bodyMarkdown(content)).toBe('# Shopping\n- [ ] buy **milk**');
  });

  it('renders the words alone', () => {
    expect(bodyText(content)).toBe('Shopping\nbuy milk\n');
  });

  it('reads a note with no content as empty', () => {
    expect(bodyLines(null)).toEqual([]);
    expect(bodyMarkdown(null)).toBe('');
    expect(bodyText('not json')).toBe('');
  });
});

describe('applyLineEdits', () => {
  it('replaces one line', () => {
    const result = edit(plain, [{ action: 'replace', line: 2, text: 'TWO' }]);
    expect(opsOf(result)).toEqual([{ insert: 'one\nTWO\nthree\nfour\n' }]);
  });

  it('replaces a range with several lines', () => {
    const result = edit(plain, [
      { action: 'replace', line: 2, endLine: 3, text: 'a\nb\nc' },
    ]);
    expect(opsOf(result)).toEqual([{ insert: 'one\na\nb\nc\nfour\n' }]);
  });

  it('inserts at the top, in the middle and at the end', () => {
    const result = edit(plain, [
      { action: 'insert', afterLine: 0, text: 'zero' },
      { action: 'insert', afterLine: 2, text: 'two and a half' },
      { action: 'insert', afterLine: 4, text: 'five' },
    ]);
    expect(opsOf(result)).toEqual([
      { insert: 'zero\none\ntwo\ntwo and a half\nthree\nfour\nfive\n' },
    ]);
  });

  it('deletes lines', () => {
    const result = edit(plain, [{ action: 'delete', line: 2, endLine: 3 }]);
    expect(opsOf(result)).toEqual([{ insert: 'one\nfour\n' }]);
  });

  it('reads every line number against the note as it was', () => {
    const result = edit(plain, [
      { action: 'delete', line: 1 },
      { action: 'replace', line: 3, text: 'THREE' },
      { action: 'insert', afterLine: 4, text: 'five' },
    ]);
    expect(opsOf(result)).toEqual([{ insert: 'two\nTHREE\nfour\nfive\n' }]);
  });

  it('keeps several inserts at one place in the order given', () => {
    const result = edit(plain, [
      { action: 'insert', afterLine: 1, text: 'a' },
      { action: 'insert', afterLine: 1, text: 'b' },
    ]);
    expect(opsOf(result)).toEqual([
      { insert: 'one\na\nb\ntwo\nthree\nfour\n' },
    ]);
  });

  it('puts an insert above the line replaced after it', () => {
    const result = edit(plain, [
      { action: 'replace', line: 2, text: 'TWO' },
      { action: 'insert', afterLine: 1, text: 'new' },
    ]);
    expect(opsOf(result)).toEqual([{ insert: 'one\nnew\nTWO\nthree\nfour\n' }]);
  });

  it('leaves the lines it does not touch exactly as stored', () => {
    const stored = [
      { insert: 'Plan' },
      { insert: '\n', attributes: { header: 2 } },
      { insert: 'see ' },
      { insert: 'this', attributes: { underline: true, color: '#ff0000' } },
      { insert: '\n', attributes: { align: 'center' } },
      { insert: 'old line\n' },
      { insert: 'done' },
      { insert: '\n', attributes: { list: 'checked' } },
    ];
    const result = edit(contentOf(stored), [
      { action: 'replace', line: 3, text: 'new **line**' },
    ]);
    expect(opsOf(result)).toEqual([
      { insert: 'Plan' },
      { insert: '\n', attributes: { header: 2 } },
      { insert: 'see ' },
      { insert: 'this', attributes: { underline: true, color: '#ff0000' } },
      { insert: '\n', attributes: { align: 'center' } },
      { insert: 'new ' },
      { insert: 'line', attributes: { bold: true } },
      { insert: '\ndone' },
      { insert: '\n', attributes: { list: 'checked' } },
    ]);
  });

  it('nests an indented item under the list item before it', () => {
    const list = contentOf([
      { insert: 'fruit' },
      { insert: '\n', attributes: { list: 'bullet' } },
      { insert: 'bread' },
      { insert: '\n', attributes: { list: 'bullet' } },
    ]);
    const result = edit(list, [
      { action: 'insert', afterLine: 1, text: '    - apples' },
    ]);
    expect(opsOf(result)).toEqual([
      { insert: 'fruit' },
      { insert: '\n', attributes: { list: 'bullet' } },
      { insert: 'apples' },
      { insert: '\n', attributes: { list: 'bullet', indent: 1 } },
      { insert: 'bread' },
      { insert: '\n', attributes: { list: 'bullet' } },
    ]);
  });

  it('reads text after a list item as its own block when it is not a list', () => {
    const list = contentOf([
      { insert: 'fruit' },
      { insert: '\n', attributes: { list: 'bullet' } },
    ]);
    const result = edit(list, [
      { action: 'insert', afterLine: 1, text: '## Next' },
    ]);
    expect(opsOf(result)).toEqual([
      { insert: 'fruit' },
      { insert: '\n', attributes: { list: 'bullet' } },
      { insert: 'Next' },
      { insert: '\n', attributes: { header: 2 } },
    ]);
  });

  it('adds a checklist item', () => {
    const list = contentOf([
      { insert: 'milk' },
      { insert: '\n', attributes: { list: 'unchecked' } },
    ]);
    const result = edit(list, [
      { action: 'insert', afterLine: 1, text: '- [x] eggs' },
    ]);
    expect(opsOf(result)).toEqual([
      { insert: 'milk' },
      { insert: '\n', attributes: { list: 'unchecked' } },
      { insert: 'eggs' },
      { insert: '\n', attributes: { list: 'checked' } },
    ]);
  });

  it('writes into a note with no text', () => {
    const result = linesToContent(
      applyLineEdits([], [{ action: 'insert', afterLine: 0, text: 'hello' }]),
    );
    expect(opsOf(result)).toEqual([{ insert: 'hello\n' }]);
  });

  it('leaves one empty line when every line is deleted', () => {
    const result = edit(plain, [{ action: 'delete', line: 1, endLine: 4 }]);
    expect(opsOf(result)).toEqual([{ insert: '\n' }]);
  });

  it.each<[string, LineEdit[]]>([
    ['a line past the end', [{ action: 'replace', line: 5, text: 'x' }]],
    ['line zero', [{ action: 'delete', line: 0 }]],
    [
      'a range that ends before it starts',
      [{ action: 'delete', line: 3, endLine: 2 }],
    ],
    ['an insert past the end', [{ action: 'insert', afterLine: 5, text: 'x' }]],
    ['a number that is not whole', [{ action: 'delete', line: 1.5 }]],
  ])('refuses %s', (_name, edits) => {
    expect(() => applyLineEdits(bodyLines(plain), edits)).toThrow(
      LineEditError,
    );
  });

  it('refuses two edits on the same line', () => {
    expect(() =>
      applyLineEdits(bodyLines(plain), [
        { action: 'replace', line: 2, endLine: 3, text: 'x' },
        { action: 'delete', line: 3 },
      ]),
    ).toThrow('Two edits touch the same line');
  });

  it('allows an insert right after a replaced range', () => {
    const result = edit(plain, [
      { action: 'replace', line: 1, endLine: 2, text: 'x' },
      { action: 'insert', afterLine: 2, text: 'y' },
    ]);
    expect(opsOf(result)).toEqual([{ insert: 'x\ny\nthree\nfour\n' }]);
  });
});

describe('markdownToContent', () => {
  it('turns Markdown into stored content', () => {
    expect(opsOf(markdownToContent('# Hi\n- [ ] task'))).toEqual([
      { insert: 'Hi' },
      { insert: '\n', attributes: { header: 1 } },
      { insert: 'task' },
      { insert: '\n', attributes: { list: 'unchecked' } },
    ]);
  });

  it('turns no text into one empty line', () => {
    expect(opsOf(markdownToContent(''))).toEqual([{ insert: '\n' }]);
  });
});
