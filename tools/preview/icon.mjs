// Draws the app icon from the game's own art.
// Usage: node icon.mjs
import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';
import { createCanvas, game, Pen, root } from './swift2js.mjs';

const SIZE = 1024;
const canvas = createCanvas(SIZE, SIZE), c = canvas.getContext('2d');

// Morning wall and table.
let g = c.createLinearGradient(0, 0, SIZE, SIZE);
g.addColorStop(0, '#ffe3a0'); g.addColorStop(0.55, '#f0b24e'); g.addColorStop(1, '#d98a34');
c.fillStyle = g; c.fillRect(0, 0, SIZE, SIZE);
g = c.createLinearGradient(0, 770, 0, SIZE);
g.addColorStop(0, '#9accbb'); g.addColorStop(1, '#4c8577');
c.fillStyle = g; c.fillRect(0, 770, SIZE, SIZE - 770);
c.fillStyle = 'rgba(255,250,225,0.8)'; c.fillRect(0, 770, SIZE, 5);
g = c.createRadialGradient(200, 160, 0, 200, 160, 760);
g.addColorStop(0, 'rgba(255,250,220,0.75)'); g.addColorStop(1, 'rgba(255,240,190,0)');
c.fillStyle = g; c.fillRect(0, 0, SIZE, SIZE);

const p = new Pen(c);
const stage = new game.Stage(new game.BrewSession(game.DrinkMenu.drinks[0]));
stage.layers = [new game.CupLayer(0, 252, 236, 202, 44, 1), new game.CupLayer(10, 58, 24, 10, 58, 1)];
stage.drops = [new game.Droplet(0, -158, 0, 330, 10, 0)];
p.translate(SIZE / 2, 958);
p.scale(2.38, 2.38);
game.softSpot(p, 34, 8, 130, 34, 0.08, 0.7);
game.drawGlassBack(p);
game.drawContents(p, stage);
game.drawGlassFront(p, false);
p.save(); p.translate(0, -205); game.drawPhinBody(p); p.restore();
p.save(); p.translate(0, -304); game.drawPhinLid(p); p.restore();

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
