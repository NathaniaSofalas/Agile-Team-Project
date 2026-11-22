import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.dirname(fileURLToPath(import.meta.url));
const document = JSON.parse(await fs.readFile(path.join(root, 'design-data.json'), 'utf8'));
const nodes = document.nodeChanges;
const find = id => nodes.find(node => node.guid.localID === id && node.guid.sessionID === 1);
const children = node => nodes.filter(child => child.parentIndex?.guid.localID === node.guid.localID && child.parentIndex?.guid.sessionID === node.guid.sessionID).sort((a, b) => a.parentIndex.position < b.parentIndex.position ? -1 : 1);
const escape = text => String(text).replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('"', '&quot;');
const color = (value, opacity = 1) => `rgba(${Math.round(value.r * 255)},${Math.round(value.g * 255)},${Math.round(value.b * 255)},${(value.a ?? 1) * opacity})`;
const visiblePaint = paints => paints?.find(paint => paint.visible !== false);
const sections = [316, 44, 80, 116, 149, 210, 241, 293];
const anchors = { 44: 'home', 80: 'solutions', 116: 'how-it-works', 149: 'parameters', 210: 'pilot', 241: 'team' };
const links = { 55: '#how-it-works', 57: '#pilot', 323: '#home', 324: '#how-it-works', 325: '#parameters', 326: '#pilot', 327: '#solutions', 328: '#team' };
const buttons = new Set([298, 332]);
const headings = new Set([82, 118, 151, 213, 243, 296]);
const rows = new Set([83, 120, 164, 222, 247]);
const css = [];

// Figma stores vector commands as a byte opcode followed by little-endian floats.
function vectorPath(index) {
  const bytes = Uint8Array.from(Object.values(document.blobs[index].bytes));
  const view = new DataView(bytes.buffer);
  let offset = 0;
  const commands = [];
  while (offset < bytes.length) {
    const opcode = bytes[offset++];
    const count = [0, 2, 2, 4, 6][opcode];
    if (count === undefined) throw new Error(`Unknown vector opcode ${opcode}`);
    const values = [];
    for (let i = 0; i < count; i++) {
      values.push(Number(view.getFloat32(offset, true).toFixed(4)));
      offset += 4;
    }
    commands.push(['Z', 'M', 'L', 'Q', 'C'][opcode] + values.join(' '));
  }
  return commands.join(' ');
}

function render(node) {
  if (node.visible === false) return '';
  const id = node.guid.localID;
  // The file still has an obsolete editorial note above the populated team cards.
  if (id === 246) return '';
  const fill = visiblePaint(node.fillPaints);
  const stroke = visiblePaint(node.strokePaints);
  const width = node.size?.x ?? 0;
  const height = node.size?.y ?? 0;
  const style = [`left:${node.transform?.m02 ?? 0}px`, `top:${node.transform?.m12 ?? 0}px`, `width:${width}px`, `height:${height}px`];
  if (node.opacity !== undefined) style.push(`opacity:${node.opacity}`);
  if (node.cornerRadius) style.push(`border-radius:${node.cornerRadius}px`);
  if (node.type === 'ELLIPSE') style.push('border-radius:50%');
  if (node.clipsContent) style.push('overflow:hidden');
  const isText = node.type === 'TEXT';
  if (fill?.type === 'SOLID') style.push(`${isText ? 'color' : 'background'}:${color(fill.color, fill.opacity)}`);
  if (fill?.type === 'GRADIENT_LINEAR') style.push(`background:linear-gradient(135deg,${fill.stops.map(stop => `${color(stop.color)} ${stop.position * 100}%`).join(',')})`);
  if (stroke && node.type !== 'VECTOR') style.push(`box-shadow:inset 0 0 0 ${node.strokeWeight || 1}px ${color(stroke.color, stroke.opacity)}`);
  let tag = 'div';
  let attributes = '';
  let content = '';
  let className = 'node';
  if (sections.includes(id)) { tag = id === 316 ? 'header' : id === 293 ? 'footer' : 'section'; className += ' section'; }
  if (rows.has(id)) className += ' card-row';
  if (links[id]) { tag = 'a'; attributes += ` href="${links[id]}"`; className += ' interactive'; }
  if (buttons.has(id)) { tag = 'button'; attributes += ' type="button" data-preview'; className += ' interactive'; }
  if (isText) {
    if (!links[id]) tag = id === 53 ? 'h1' : headings.has(id) ? 'h2' : node.fontSize >= 16 && node.fontName?.style === 'Semi Bold' ? 'h3' : 'p';
    className += ' text';
    const weight = { Regular: 400, Medium: 500, 'Semi Bold': 600, Bold: 700 }[node.fontName?.style] || 400;
    style.push(`font-size:${node.fontSize}px`, `font-weight:${weight}`, `line-height:${node.lineHeight?.units === 'PIXELS' ? node.lineHeight.value + 'px' : node.lineHeight?.value || 1.45}`, `text-align:${(node.textAlignHorizontal || 'LEFT').toLowerCase()}`, `letter-spacing:${node.letterSpacing?.units === 'PERCENT' ? node.fontSize * node.letterSpacing.value / 100 : node.letterSpacing?.value || 0}px`);
    content = escape(node.textData.characters);
    if (id === 310) content = '<a href="#how-it-works">How It Works</a><a href="#parameters">7 Parameters</a><a href="#solutions">Solutions</a><button type="button" data-preview>App Prototype</button>';
    if (id === 312) content = '<a href="#pilot">Gampaha Pilot</a><a href="#team">Meet the Team</a><span>Computer Science Agile Team</span>';
  } else if (node.type === 'VECTOR') {
    const paths = [...(node.fillGeometry || []).map(geometry => `<path d="${vectorPath(geometry.commandsBlob)}" fill="${fill?.color ? color(fill.color) : 'none'}"/>`), ...(node.strokeGeometry || []).map(geometry => `<path d="${vectorPath(geometry.commandsBlob)}" fill="${stroke?.color ? color(stroke.color) : 'none'}"/>`)];
    content = `<svg width="100%" height="100%" viewBox="0 0 ${width} ${height}" aria-hidden="true" style="overflow:visible">${paths.join('')}</svg>`;
  } else if (fill?.type === 'IMAGE') {
    const hash = Buffer.from(Object.values(fill.image.hash)).toString('hex');
    content = `<img src="assets/${hash}.png" alt="${escape(node.name)}" width="${width}" height="${height}" style="object-fit:${fill.imageScaleMode === 'FIT' ? 'contain' : 'fill'}" ${id === 70 ? 'fetchpriority="high"' : ''}>`;
  } else content = children(node).map(render).join('');
  if (id === 329) content = '<button type="button" data-language="en" aria-label="Preview app in English">English</button><span>|</span><button type="button" data-language="si" lang="si" aria-label="Preview app in Sinhala">සිංහල</button><span>|</span><button type="button" data-language="ta" lang="ta" aria-label="Preview app in Tamil">தமிழ்</button>';
  if (id === 316) content += '<button class="menu-toggle" type="button" aria-expanded="false" aria-controls="mobile-menu" aria-label="Open navigation">☰</button><nav id="mobile-menu" hidden aria-label="Mobile navigation"><a href="#how-it-works">How It Works</a><a href="#parameters">7 Parameters</a><a href="#pilot">Gampaha Pilot</a><a href="#solutions">Solutions</a><a href="#team">Team</a><button type="button" data-preview>View App Prototype</button></nav>';
  css.push(`#n${id} {\n  ${style.join(';\n  ')};\n}`);
  return `<${tag} id="n${id}" class="${className}"${anchors[id] ? ` data-anchor="${anchors[id]}"` : ''}${attributes}>${anchors[id] ? `<span class="anchor-target" id="${anchors[id]}" aria-hidden="true"></span>` : ''}${content}</${tag}>`;
}

const body = sections.map(id => render(find(id))).join('\n');
const dialog = await fs.readFile(path.join(root, 'preview.html'), 'utf8');
await fs.writeFile(path.join(root, 'dist/design.css'), css.join('\n'));
await fs.writeFile(path.join(root, 'dist/index.html'), `<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><meta name="theme-color" content="#10294c"><meta name="description" content="Meet FloH2O, automated water testing and accessible trilingual guidance, engineered for Sri Lanka’s communities."><title>FloH2O — Clarity in every drop</title><link rel="icon" href="assets/favicon.svg" type="image/svg+xml"><link rel="preload" href="assets/inter-400.ttf" as="font" type="font/ttf" crossorigin><link rel="stylesheet" href="design.css"><link rel="stylesheet" href="styles.css"><script src="app.js" defer></script></head><body><a class="skip-link" href="#home">Skip to content</a><main id="page">${body}</main>${dialog}</body></html>`);
console.log('Built the FloH2O frontend from the original Figma layer data.');
