// render-docx.js - turn one book (JSON written by tools/build-guides.py) into a Word document.
//
// Usage: node render-docx.js BOOK.json PNG-FOLDER OUT.docx [--markers] [--pages PAGES.json]
//
//   --markers      first pass: put an invisible marker into every heading of the
//                  table of contents, so that its page can be read from a PDF
//   --pages FILE   second pass: page numbers per heading, as found in the first pass
//
// The table of contents is a real Word field (Word refreshes it when the file
// is opened) that also carries ready-made entries with page numbers, so that
// viewers which do not refresh fields show a complete table too.
// Needs the npm package "docx".
const fs = require('fs');
const path = require('path');
const {
  Document, Packer, Paragraph, TextRun, HeadingLevel, AlignmentType, Table, TableRow, TableCell, WidthType, ShadingType,
  BorderStyle, ImageRun, TableOfContents, Header, Footer, PageNumber, LevelFormat, TabStopType, Tab, Bookmark, VerticalAlign,
  InternalHyperlink, LeaderType,
} = require('docx');

const [bookFile, pngDir, outFile, ...flags] = process.argv.slice(2);
if (!bookFile || !pngDir || !outFile) { console.error('Usage: node render-docx.js BOOK.json PNG-FOLDER OUT.docx [--markers] [--pages PAGES.json]'); process.exit(2); }
const markers = flags.includes('--markers');
const pages = flags.includes('--pages') ? JSON.parse(fs.readFileSync(flags[flags.indexOf('--pages') + 1], 'utf8')) : {};
const book = JSON.parse(fs.readFileSync(bookFile, 'utf8'));

const FONT = 'Arial';
const MONO = 'Courier New';
const CONTENT = 9360;            // US Letter, 1 inch margins: 6.5 inch = 9360 twentieths of a point
const INK = '1F2933';
const ACCENT = '1F4E79';
const SOFT = 'EAF1F8';
const GRID = 'B8C4D0';

// `code` and **bold** inside a text become runs.
function runs(text, base = {}) {
  const out = [];
  const re = /(`[^`]+`|\*\*[^*]+\*\*)/g;
  let last = 0;
  let m;
  while ((m = re.exec(text)) !== null) {
    if (m.index > last) out.push(new TextRun({ text: text.slice(last, m.index), ...base }));
    const token = m[0];
    if (token[0] === '`') out.push(new TextRun({ ...base, text: token.slice(1, -1), font: MONO, size: (base.size || 22) - 2 }));
    else out.push(...runs(token.slice(2, -2), { ...base, bold: true }));
    last = m.index + token.length;
  }
  if (last < text.length) out.push(new TextRun({ text: text.slice(last), ...base }));
  return out;
}

function pngSize(file) {
  const b = fs.readFileSync(file);
  return { width: b.readUInt32BE(16), height: b.readUInt32BE(20), data: b };
}

const border = { style: BorderStyle.SINGLE, size: 4, color: GRID };
const borders = { top: border, bottom: border, left: border, right: border };

function cell(text, width, opts = {}) {
  return new TableCell({
    width: { size: width, type: WidthType.DXA },
    borders,
    verticalAlign: VerticalAlign.TOP,
    margins: { top: 60, bottom: 60, left: 100, right: 100 },
    shading: opts.fill ? { type: ShadingType.CLEAR, color: 'auto', fill: opts.fill } : undefined,
    children: [new Paragraph({ spacing: { before: 0, after: 0 }, children: runs(text, { size: 19, bold: opts.bold, color: INK }) })],
  });
}

function table(block) {
  const widths = block.widths.map((f) => Math.round(f * CONTENT));
  widths[widths.length - 1] += CONTENT - widths.reduce((a, b) => a + b, 0);
  const rows = [];
  const hasHead = block.head.some((h) => h !== '');
  if (hasHead) rows.push(new TableRow({ tableHeader: true, cantSplit: true, children: block.head.map((h, i) => cell(h, widths[i], { fill: 'DCE6F1', bold: true })) }));
  for (const r of block.rows) {
    rows.push(new TableRow({ cantSplit: true, children: r.map((c, i) => cell(c, widths[i], (!hasHead && i === 0) ? { fill: 'F2F5F8', bold: true } : {})) }));
  }
  return new Table({ width: { size: CONTENT, type: WidthType.DXA }, columnWidths: widths, rows });
}

const hasParts = book.blocks.some((b) => b.t === 'part');
let seenPart = false;
let listInstance = 0;
let tocIndex = 0;
const toc = [];
const children = [];

function heading(text, level, extra = {}) {
  // level 1 and 2 go into the table of contents
  const kids = [];
  if (level <= 2) {
    tocIndex += 1;
    const id = `toc_${tocIndex}`;
    toc.push({ title: text, level, page: pages[id] || '', href: id });
    kids.push(new Bookmark({ id, children: [new TextRun({ text })] }));
    if (markers) kids.push(new TextRun({ text: ` [[${id}]]`, size: 2, color: 'FFFFFF' }));
  } else {
    kids.push(new TextRun({ text }));
  }
  const map = { 1: HeadingLevel.HEADING_1, 2: HeadingLevel.HEADING_2, 3: HeadingLevel.HEADING_3, 4: HeadingLevel.HEADING_4 };
  // The outline level makes the heading a bookmark in the PDF and an entry in Word's navigation pane.
  return new Paragraph({ heading: map[level], outlineLevel: level - 1, children: kids, ...extra });
}

for (const b of book.blocks) {
  switch (b.t) {
    case 'part':
      seenPart = true;
      children.push(heading(b.text, 1, { pageBreakBefore: true, alignment: AlignmentType.CENTER, spacing: { before: 4200, after: 240 } }));
      break;
    case 'h1':
      children.push(heading(b.text, hasParts && seenPart ? 2 : 1, { pageBreakBefore: true }));
      break;
    case 'h2':
      children.push(heading(b.text, hasParts && seenPart ? 3 : 2));
      break;
    case 'h3':
      children.push(heading(b.text, hasParts && seenPart ? 4 : 3));
      break;
    case 'p':
      children.push(new Paragraph({ spacing: { before: 0, after: 140, line: 288 }, children: runs(b.text) }));
      break;
    case 'note':
      children.push(new Paragraph({
        spacing: { before: 80, after: 200, line: 288 },
        indent: { left: 200, right: 200 },
        shading: { type: ShadingType.CLEAR, color: 'auto', fill: SOFT },
        border: { left: { style: BorderStyle.SINGLE, size: 24, color: ACCENT, space: 8 } },
        children: runs(b.text, { italics: true }),
      }));
      break;
    case 'bullets':
      for (const item of b.items) children.push(new Paragraph({ numbering: { reference: 'bullets', level: 0 }, spacing: { before: 0, after: 80, line: 276 }, children: runs(item) }));
      children.push(new Paragraph({ spacing: { before: 0, after: 60 }, children: [] }));
      break;
    case 'steps':
      listInstance += 1;
      for (const item of b.items) children.push(new Paragraph({ numbering: { reference: 'steps', level: 0, instance: listInstance }, spacing: { before: 0, after: 80, line: 276 }, children: runs(item) }));
      children.push(new Paragraph({ spacing: { before: 0, after: 60 }, children: [] }));
      break;
    case 'code':
      b.lines.forEach((line, i) => children.push(new Paragraph({
        keepLines: true,
        spacing: { before: i === 0 ? 60 : 0, after: i === b.lines.length - 1 ? 180 : 0 },
        shading: { type: ShadingType.CLEAR, color: 'auto', fill: 'F3F4F6' },
        indent: { left: 120, right: 120 },
        children: [new TextRun({ text: line, font: MONO, size: 17 })],
      })));
      break;
    case 'table':
      children.push(table(b));
      children.push(new Paragraph({ spacing: { before: 0, after: 160 }, children: [] }));
      break;
    case 'image': {
      const img = pngSize(path.join(pngDir, b.file));
      // The diagrams are drawn at double size; never wider than the text, never taller than most of a page.
      const scale = Math.min(1, 610 / (img.width / 2), 700 / (img.height / 2));
      const w = Math.round((img.width / 2) * scale);
      const h = Math.round((img.height / 2) * scale);
      children.push(new Paragraph({
        alignment: AlignmentType.CENTER, keepNext: true, spacing: { before: 160, after: 60 },
        children: [new ImageRun({ type: 'png', data: img.data, transformation: { width: w, height: h }, altText: { title: b.title, description: `Diagram: ${b.title}`, name: b.file } })],
      }));
      children.push(new Paragraph({ alignment: AlignmentType.CENTER, spacing: { before: 0, after: 220 }, children: [new TextRun({ text: `Figure: ${b.title}`, italics: true, size: 18, color: '52606D' })] }));
      break;
    }
    default:
      throw new Error(`unknown block type ${b.t}`);
  }
}

// The ready-made lines of the table of contents: top level bold, second level
// indented, each a link to its heading, page number at the right margin.
function tocLines() {
  return toc.map((e) => {
    const top = e.level === 1;
    const look = { bold: top, size: top ? 21 : 20, color: INK };
    return new Paragraph({
      tabStops: [{ type: TabStopType.RIGHT, position: CONTENT, leader: LeaderType.DOT }],
      indent: top ? undefined : { left: 360 },
      spacing: { before: top ? 100 : 0, after: 30 },
      children: [new InternalHyperlink({ anchor: e.href, children: [new TextRun({ text: e.title, ...look }), new TextRun({ children: [new Tab(), String(e.page)], ...look })] })],
    });
  });
}

const front = [
  new Paragraph({ spacing: { before: 3400, after: 0 }, children: [new TextRun({ text: book.title, bold: true, size: 64, color: ACCENT })] }),
  new Paragraph({ spacing: { before: 60, after: 300 }, border: { bottom: { style: BorderStyle.SINGLE, size: 12, color: ACCENT, space: 8 } }, children: [new TextRun({ text: book.subtitle, size: 44, color: ACCENT })] }),
  new Paragraph({ spacing: { before: 200, after: 2600, line: 320 }, children: [new TextRun({ text: book.tagline, size: 24, color: '52606D' })] }),
  new Paragraph({ spacing: { before: 0, after: 60 }, children: [new TextRun({ text: `Version ${book.version}`, size: 22, color: INK })] }),
  new Paragraph({ spacing: { before: 0, after: 0 }, children: [new TextRun({ text: `Versions verified on ${book.date}`, size: 22, color: INK })] }),
  new Paragraph({ pageBreakBefore: true, spacing: { before: 0, after: 240 }, children: [new TextRun({ text: 'Contents', bold: true, size: 36, color: ACCENT })] }),
  new TableOfContents('Contents', { hyperlink: true, headingStyleRange: '1-2', contentChildren: tocLines(), beginDirty: true }),
];

const small = { size: 16, color: '7B8794' };
const headingStyle = (size, before, after, color) => ({ run: { font: FONT, size, bold: true, color }, paragraph: { spacing: { before, after }, keepNext: true } });
const doc = new Document({
  creator: 'Kubernetes Platform Toolkit',
  title: `${book.title} - ${book.subtitle}`,
  description: book.tagline,
  features: { updateFields: false },
  styles: {
    default: {
      document: { run: { font: FONT, size: 22, color: INK } },
      heading1: headingStyle(38, 0, 240, ACCENT),
      heading2: hasParts ? headingStyle(34, 0, 200, ACCENT) : headingStyle(27, 320, 140, ACCENT),
      heading3: hasParts ? headingStyle(25, 300, 120, ACCENT) : headingStyle(23, 240, 100, INK),
      heading4: headingStyle(22, 200, 80, INK),
    },
    // Page number fields take their look from the paragraph style, so the footer has one of its own.
    paragraphStyles: [{ id: 'FooterSmall', name: 'Footer Small', basedOn: 'Normal', run: { font: FONT, size: 16, color: '7B8794' } }],
  },
  numbering: {
    config: [
      { reference: 'bullets', levels: [{ level: 0, format: LevelFormat.BULLET, text: '\u2022', alignment: AlignmentType.LEFT, style: { paragraph: { indent: { left: 560, hanging: 280 } } } }] },
      { reference: 'steps', levels: [{ level: 0, format: LevelFormat.DECIMAL, text: '%1.', alignment: AlignmentType.LEFT, style: { paragraph: { indent: { left: 560, hanging: 360 } } } }] },
    ],
  },
  sections: [{
    properties: { page: { size: { width: 12240, height: 15840 }, margin: { top: 1440, right: 1440, bottom: 1440, left: 1440 } }, titlePage: true },
    headers: {
      default: new Header({ children: [new Paragraph({ alignment: AlignmentType.RIGHT, children: [new TextRun({ text: book.footer, size: 16, color: '7B8794' })] })] }),
      first: new Header({ children: [new Paragraph({ children: [] })] }),
    },
    footers: {
      default: new Footer({
        children: [new Paragraph({
          style: 'FooterSmall',
          tabStops: [{ type: TabStopType.RIGHT, position: CONTENT }],
          border: { top: { style: BorderStyle.SINGLE, size: 4, color: GRID, space: 6 } },
          children: [new TextRun({ text: `Version ${book.version}`, ...small }),
            new TextRun({ children: [new Tab(), 'Page '], ...small }), new TextRun({ children: [PageNumber.CURRENT], ...small }),
            new TextRun({ text: ' of ', ...small }), new TextRun({ children: [PageNumber.TOTAL_PAGES], ...small })],
        })],
      }),
      first: new Footer({ children: [new Paragraph({ children: [] })] }),
    },
    children: [...front, ...children],
  }],
});

Packer.toBuffer(doc).then((buffer) => {
  fs.writeFileSync(outFile, buffer);
  console.log(`${path.basename(outFile)}: ${book.blocks.length} blocks, ${toc.length} entries in the table of contents`);
});
