// Reads the game's drawing and stage code and turns it into JavaScript.
//
// This is not a Swift compiler. It handles the plain subset of Swift used in
// App/Sources/Art (except Pen.swift), App/Sources/Game/Stage.swift and a few
// core files, which is enough to look at the art and play a cup on Linux.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { createCanvas, GlobalFonts, Path2D } from '@napi-rs/canvas';

export const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');

const FILES = [
  'Packages/PhinCore/Sources/PhinCore/Ingredient.swift',
  'Packages/PhinCore/Sources/PhinCore/DrinkMenu.swift',
  'Packages/PhinCore/Sources/PhinCore/BrewSession.swift',
  'App/Sources/Game/Stage.swift',
  'App/Sources/Art/Engraver.swift',
  'App/Sources/Art/Etchings.swift',
  'App/Sources/Art/StageArt.swift',
];

const params = (list) => list.split(/,\s*(?=[\w_]+(?:\s+\w+)?\s*:)/).filter((x) => x.trim())
  .map((x) => x.split(':')[0].trim().split(/\s+/).pop()).join(', ');

export function transpile(source) {
  const out = [];
  const scopes = []; // what each open brace belongs to
  const statics = [];
  for (let line of source.split('\n')) {
    line = line.replace(/(^|\s)\/\/.*$/, '');
    if (/^\s*(import|typealias) /.test(line) || /^\s*@discardableResult\s*$/.test(line)) continue;
    line = line.replace(/\b(public |private |fileprivate |internal\(set\) |mutating |final |override )/g, '');
    const inType = scopes[scopes.length - 1]?.kind === 'type' || scopes[scopes.length - 1]?.kind === 'enum';
    const top = scopes[scopes.length - 1];
    let m;

    // Closures on one line, with typed arguments.
    line = line.replace(/\{ \(([^()]*)\) -> [\w[\]]+ in (.*?) \}(?=[),]|$)/g, (_, list, body) => `((${params(list)}) => (${body}))`);
    // Numbers, literals and small idioms.
    line = line.replace(/(\d)_(\d)/g, '$1$2')
      .replace(/(\S+)\.removeAll \{ (.*) \}/, (_, a, body) => `${a} = ${a}.filter(($0) => !(${body}))`)
      .replace(/\.sort \{ \$0\.(\w+) < \$1\.\1 \}/, '.sort((a, b) => a.$1 - b.$1)')
      .replace(/\.(filter|first) \{ (.*?) \}/g, (_, f, body) => `.${f === 'first' ? 'find' : 'filter'}(($0) => ${body})`)
      .replace(/\.truncatingRemainder\(dividingBy: (\w+)\)/, ' % $1')
      .replace(/\.removeFirst\(\)/g, '.shift()').replace(/\.removeLast\(\)/g, '.pop()').replace(/\.append\(/g, '.push(').replace(/\.contains\(/g, '.includes(')
      .replace(/\.count\b/g, '.length').replace(/(\S+)\.isEmpty\b/g, '$1.length === 0')
      .replace(/(!?)([\w.]+)\.length === 0/g, (_, n, a) => (n ? `${a}.length !== 0` : `${a}.length === 0`))
      .replace(/ == /g, ' === ').replace(/ != nil/g, ' != null').replace(/ === nil/g, ' == null').replace(/\bnil\b/g, 'null')
      .replace(/(?<![\w)\]}.$])\.([a-z]\w*)/g, '"$1"')
      .replace(/\.rawValue\b/g, '').replace(/\ballCases\b/g, 'allCases');

    // Declarations.
    if ((m = line.match(/^(\s*)enum (\w+)(?:: [\w, ]+)? \{/))) { scopes.push({ kind: 'enum', name: m[2], cases: [] }); out.push(`${m[1]}var ${m[2]} = class {`); continue; }
    if ((m = line.match(/^(\s*)(?:struct|class) (\w+)(?:: [\w, ]+)? \{/))) { scopes.push({ kind: 'type', name: m[2], fields: [], start: out.length + 1 }); out.push(`${m[1]}var ${m[2]} = class {`); continue; }
    if (inType) {
      if ((m = line.match(/^\s*case (.*)$/))) { m[1].split(',').forEach((c) => top.cases.push(c.trim())); continue; }
      if ((m = line.match(/^\s*static let (\w+)[^=]*= (.*)$/))) { statics.push([top.name, m[1]]); out.push(`static ${m[1]} = ${m[2].replace(/;$/, '')}`); if (/[[({]$/.test(m[2])) scopes.push({ kind: 'literal' }); continue; }
      if ((m = line.match(/^\s*static func (\w+)\((.*)\)(?: -> .*)? \{/))) { out.push(`static ${m[1]}(${params(m[2])}) {`); scopes.push({ kind: 'block' }); continue; }
      if ((m = line.match(/^\s*(?:let|var) (\w+)\s*:\s*([^={]+?)\s*(?:= (.*))?$/))) { top.fields.push([m[1], m[3], /\?$/.test(m[2])]); continue; }
      if ((m = line.match(/^\s*var (\w+): .* \{$/))) { out.push(`get ${m[1]}() {`); scopes.push({ kind: 'block', self: true }); continue; }
      if ((m = line.match(/^\s*init\((.*)\) \{/))) {
        top.hasInit = true;
        out.push(`constructor(${params(m[1])}) {`, `this.__fields();`); scopes.push({ kind: 'block', self: true }); continue;
      }
      if ((m = line.match(/^\s*func (\w+)\((.*)\)(?: -> .*)? \{(.*)$/))) { out.push(`${m[1]}(${params(m[2])}) {`); scopes.push({ kind: 'block', self: true }); continue; }
    }
    if ((m = line.match(/^\s*func (\w+)\((.*)\)(?: -> \S+)? \{(.*)$/))) {
      line = `function ${m[1]}(${params(m[2])}) {${m[3]}`;
    } else {
      // Statements.
      line = line.replace(/^(\s*)guard let drink = (?:self\.)?drink else \{ (.*) \}/, '$1var drink = typeof this.drink === "function" ? arguments[0] : this.drink; if (drink == null) { $2 }')
        .replace(/^(\s*)guard let (\w+) = (.*) else \{ (.*) \}/, '$1const $2 = $3; if ($2 == null) { $4 }')
        .replace(/^(\s*)guard (.*) else \{ (.*) \}/, '$1if (!($2)) { $3 }')
        .replace(/^(\s*)(\} else )?if let (\w+) = (.*) \{$/, '$1$2if (($3 = $4) != null) {')
        .replace(/^(\s*)(\} else )?if ([^(].*|\(.*) \{$/, (all, a, b, c) => (/^\(\(\w+ = /.test(c) || /^\(/.test(c) && /\) != null\)$/.test(c) ? all : `${a}${b || ''}if (${c}) {`))
        .replace(/^(\s*)if (.*?) \{ (.*) \}$/, (all, a, c, d) => (/^\(!/.test(c) ? all : `${a}if (${c}) { ${d} }`))
        .replace(/^(\s*)while (.*) \{$/, '$1while ($2) {')
        .replace(/^(\s*)for (\w+) in (\d+)\.\.<(.*?) \{(.*)$/, (_, a, v, from, n, rest) => { const i = v === '_' ? `_${out.length}` : v; return `${a}for (let ${i} = ${from}; ${i} < ${n}; ${i}++) {${rest}`; })
        .replace(/^(\s*)for (\w+) in (\w+) where (.*) \{$/, '$1for (const $2 of $3) if ($4) {')
        .replace(/^(\s*)for (\w+) in (.*?)( \{.*)$/, '$1for (const $2 of $3)$4')
        .replace(/^(\s*)switch (.*) \{$/, '$1switch ($2) { case undefined:')
        .replace(/^(\s*)case ("[^:]*"):/, (_, a, list) => `${a}break; ${list.split(/,\s*/).map((c) => `case ${c}:`).join(' ')}`)
        .replace(/^(\s*)default:/, '$1break; default:')
        .replace(/^(\s*)(?:let|var) (\w+)(?:\s*:\s*[^=]+?)? = /, '$1var $2 = ')
        .replace(/([(,]\s*|^\s+)(\w+): (?!.*\?.*:$)/g, (all, pre, name) => (/case|default/.test(name) ? all : pre));
    }
    line = line.replace(/\bself\b/g, 'this').replace(/\?\?=/g, '??=');
    const opens = (line.match(/[{]/g) || []).length, closes = (line.match(/[}]/g) || []).length;
    if (/^\s*[\])]\s*$/.test(line) && top?.kind === 'literal') { scopes.pop(); out.push(line); continue; }
    for (let i = 0; i < closes && closes > opens; i++) {
      const s = scopes.pop();
      if (s?.kind === 'enum') {
        s.cases.forEach((c, i) => out.push(`static ${c} = ${s.name === 'BrewStep' ? i : JSON.stringify(c)};`));
        if (s.name !== "BrewStep") out.push(`static allCases = ${JSON.stringify(s.cases)};`);
      }
      if (s?.kind === 'type') {
        const need = s.fields.map(([n]) => n);
        out.push(`__fields() { ${s.fields.map(([n, v]) => `this.${n} = ${v ?? 'null'};`).join(' ')} }`);
        if (!s.hasInit) out.push(`constructor(${need.join(', ')}) { this.__fields(); ${need.map((n) => `if (${n} !== undefined) this.${n} = ${n};`).join(' ')} }`);
      }
    }
    if (opens > closes) scopes.push({ kind: 'block' });
    out.push(line);
  }
  return out.join('\n');
}

for (const face of ['Regular', 'Italic', 'Bold']) GlobalFonts.registerFromPath(path.join(root, `App/Resources/Fonts/OldStandardTT-${face}.ttf`), `Old ${face}`);

/** The same pen as App/Sources/Art/Pen.swift. */
class Pen {
  constructor(ctx, prints = {}) { this.c = ctx; this.prints = prints; this.path = new Path2D(); }
  save() { this.c.save(); } restore() { this.c.restore(); }
  translate(x, y) { this.c.translate(x, y); } rotate(a) { this.c.rotate(a); } scale(x, y) { this.c.scale(x, y); }
  alpha(a) { this.c.globalAlpha *= Math.min(1, Math.max(0, a)); }
  layer(draw) {
    const { width, height } = this.c.canvas, sheet = createCanvas(width, height), ctx = sheet.getContext('2d');
    ctx.setTransform(this.c.getTransform());
    draw(new Pen(ctx, this.prints));
    this.c.save(); this.c.setTransform(1, 0, 0, 1, 0, 0); this.c.drawImage(sheet, 0, 0); this.c.restore();
  }
  begin() { this.path = new Path2D(); }
  move(x, y) { this.path.moveTo(x, y); } line(x, y) { this.path.lineTo(x, y); }
  arc(x, y, rx, ry, a0, a1, back) { if (rx > 0.001 && ry > 0.001) this.path.ellipse(x, y, rx, ry, 0, a0, a1, back); }
  close() { this.path.closePath(); }
  oval(x, y, rx, ry) { this.path.moveTo(x + Math.abs(rx), y); this.path.ellipse(x, y, Math.abs(rx), Math.abs(ry), 0, 0, Math.PI * 2); }
  ell(...a) { this.begin(); this.oval(...a); }
  rect(x, y, w, h) { this.begin(); this.path.rect(x, y, w, h); }
  fill(shade) { this.c.fillStyle = shade; this.c.fill(this.path); }
  clear() { this.c.save(); this.c.globalCompositeOperation = 'destination-out'; this.fill('#000'); this.c.restore(); }
  stroke(shade, w) { this.c.strokeStyle = shade; this.c.lineWidth = w; this.c.stroke(this.path); }
  clip() { this.c.clip(this.path); }
  stamp(name) { const p = this.prints[name]; if (!p) throw new Error(`no print called ${name}`); this.c.drawImage(p.canvas, p.x, p.y, p.w, p.h); }
  text(words, x, y, size, shade) { this.c.font = `${size}px "Old Italic"`; this.c.fillStyle = shade; this.c.fillText(words, x, y); return this.c.measureText(words).width; }
}

class Dice {
  constructor(seed) { this.state = seed >>> 0; }
  next() {
    this.state = (this.state + 0x6D2B79F5) >>> 0;
    let t = this.state;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  }
}

const PRELUDE = `
const pi = Math.PI, tau = Math.PI * 2;
const { abs, min, max, exp, ceil } = Math;
const sine = Math.sin, cosine = Math.cos, root = Math.sqrt, power = Math.pow, distance = Math.hypot, angleOf = Math.atan2;
const CGFloat = (x) => x, Double = (x) => x, Int = Math.trunc;
const clamp = (x, a, b) => min(b, max(a, x)), lerp = (a, b, t) => a + (b - a) * t;
const smooth = (a, b, x) => { const t = clamp((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t); };
const approach = (v, goal, speed, dt) => goal + (v - goal) * exp(-speed * dt);
const rnd = (a, b) => a + Math.random() * (b - a);
const hex = (v) => '#' + v.toString(16).padStart(6, '0');
const makeDrink = Object;
`;

export function load() {
  let code = FILES.map((f) => transpile(fs.readFileSync(path.join(root, f), 'utf8'))).join('\n');
  // Classes and pens are made without "new" in Swift.
  const types = [...code.matchAll(/^\s*var (\w+) = class/gm)].map((m) => m[1]).concat('Dice');
  code = code.replace(new RegExp(`(?<![\\w.])(${types.join('|')})\\(`, 'g'), 'new $1(');
  // Steps are compared by order, so they become numbers.
  code = code.replace(/"(scoop|bloom|fill|drip|add|stir|served)"(?!\s*:\s*return "[A-Z])/g, 'BrewStep.$1').replace(/cues\.push\(BrewStep\.served\)/g, 'cues.push("served")');
  const names = [...code.matchAll(/^function (\w+)/gm)].map((m) => m[1]).concat(types.filter((t) => t !== 'Dice'));
  if (process.env.DUMP) fs.writeFileSync(process.env.DUMP, code);
  return new Function('Dice', `${PRELUDE}\nvar layer, kind;\n${code}\nreturn { barShare, cutTop, bedAt: (g) => lerp(58, 30, g), ${names.join(', ')} };`)(Dice);
}

export const game = load();
export { Pen, createCanvas };

Number.prototype.rounded = function (way) { return way === 'up' ? Math.ceil(this) : way === 'down' ? Math.floor(this) : Math.round(this); };

/** Fills an engraving in one colour. `density` is pixels for each page unit. */
export function paintInk(ctx, ink, shade) {
  ctx.fillStyle = shade;
  for (const shape of ink.shapes) { ctx.beginPath(); shape.forEach((p, i) => (i ? ctx.lineTo(p.x, p.y) : ctx.moveTo(p.x, p.y))); ctx.fill(); }
  for (const b of ink.blots) { ctx.beginPath(); ctx.arc(b.x, b.y, b.r, 0, Math.PI * 2); ctx.fill(); }
}

/**
 * Draws the two sheets of the screen on `ctx`, like PlayView: the ground is only drawn
 * again when what it depends on has changed. Returns a function that draws one moment.
 */
export function picture(images, stage, frame, guides) {
  let ground, last;
  return (ctx) => {
    const sheet = () => { const c = createCanvas(ctx.canvas.width, ctx.canvas.height).getContext('2d'); c.setTransform(ctx.getTransform()); return c; };
    const now = JSON.stringify(game.groundNow(stage));
    if (now !== last) { ground = sheet(); game.drawGround(new Pen(ground, images), stage, frame, guides); last = now; }
    const ink = sheet();
    game.drawInk(new Pen(ink, images), stage, frame, guides);
    ctx.save(); ctx.setTransform(1, 0, 0, 1, 0, 0);
    ctx.drawImage(ground.canvas, 0, 0); ctx.drawImage(ink.canvas, 0, 0);
    ctx.restore();
  };
}

/** The same pictures that ArtStore engraves in the app. */
export function prints(list, density) {
  return Object.fromEntries(list.map((e, i) => {
    const ink = new game.Ink(101 + i * 7, e.s), d = e.s * density;
    game.etch(ink, e.name);
    const canvas = createCanvas(Math.ceil(e.w * d), Math.ceil(e.h * d)), ctx = canvas.getContext('2d');
    ctx.translate(-e.x * d, -e.y * d); ctx.scale(density, density);
    paintInk(ctx, ink, e.pale ? '#F4ECDB' : '#231712');
    return [e.name, { canvas, x: e.x, y: e.y, w: canvas.width / d, h: canvas.height / d }];
  }));
}
