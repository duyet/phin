// Draws the app icon from the game's own art.
// Usage: node icon.mjs
import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';
import { createCanvas, game, paintInk, root } from './swift2js.mjs';

const SIZE = 1024, UNIT = 4.25; // pixels for one unit of the drawing
const canvas = createCanvas(SIZE, SIZE), c = canvas.getContext('2d');

// The phin on its axis: cut open and light on the left, whole and dark on the right.
const half = (left, ground, ink, draw) => {
  c.save();
  c.beginPath(); c.rect(left ? 0 : SIZE / 2, 0, SIZE / 2, SIZE); c.clip();
  c.fillStyle = ground; c.fillRect(0, 0, SIZE, SIZE);
  c.translate(SIZE / 2, 652); c.scale(UNIT, UNIT);
  const k = new game.Ink(7, 1);
  draw(k);
  paintInk(c, k, ink);
  c.restore();
};
const at = (k, y, draw) => { k.at(0, y, 1, 0); draw(); k.back(); };
const bed = game.cutTop + game.bedAt(0.7), drop = 54;
half(true, '#231712', '#F4ECDB', (k) => {
  game.etchCutPhin(k);
  k.only((x, y) => y > bed); game.etchPack(k); k.free();
  at(k, bed - 3.4, () => game.etchPress(k));
  for (const y of [0, 5, 10, 15]) k.stroke([new game.Pt(-game.cutR(bed - 24 + y), bed - 24 + y), new game.Pt(-9, bed - 24 + y)], (t) => (!y ? 1.7 : Math.sin(t * 11 + y * 2) > -0.4 ? 1 : 0));
  at(k, game.cutTop - 2.6, () => game.etchCutLid(k));
  at(k, drop, () => game.etchDrop(k, 13));
});
half(false, '#EFC85C', '#231712', (k) => {
  game.etchPhinFront(k);
  at(k, game.cutTop - 2.6, () => game.etchLidFront(k));
  at(k, drop, () => game.etchDrop(k, 13));
});

// The App Store refuses icons with an alpha channel, so write plain RGB.
const rgba = c.getImageData(0, 0, SIZE, SIZE).data;
const rows = Buffer.alloc((SIZE * 3 + 1) * SIZE);
for (let y = 0; y < SIZE; y++) for (let x = 0; x < SIZE; x++) for (let k = 0; k < 3; k++) {
  rows[y * (SIZE * 3 + 1) + 1 + x * 3 + k] = rgba[(y * SIZE + x) * 4 + k];
}
const chunk = (type, data) => {
  const body = Buffer.concat([Buffer.from(type), data]), out = Buffer.alloc(body.length + 8);
  out.writeUInt32BE(data.length, 0); body.copy(out, 4); out.writeUInt32BE(zlib.crc32(body), body.length + 4);
  return out;
};
const head = Buffer.alloc(13);
head.writeUInt32BE(SIZE, 0); head.writeUInt32BE(SIZE, 4); head[8] = 8; head[9] = 2;
const png = Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', head), chunk('IDAT', zlib.deflateSync(rows, { level: 9 })), chunk('IEND', Buffer.alloc(0))]);
const file = path.join(root, 'App/Resources/Assets.xcassets/AppIcon.appiconset/icon-1024.png');
fs.mkdirSync(path.dirname(file), { recursive: true });
fs.writeFileSync(file, png);
console.log(path.relative(root, file));
