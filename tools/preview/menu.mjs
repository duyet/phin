// Draws the twelve finished drinks and the ten jars to out/menu.png.
// Usage: node menu.mjs
import fs from 'node:fs';
import path from 'node:path';
import { createCanvas, game, paintInk, Pen, prints } from './swift2js.mjs';

const D = 2, S = 0.63, c = createCanvas(1200 * D, 720 * D), ctx = c.getContext('2d');
ctx.scale(D, D);
ctx.fillStyle = '#F1E9D8'; ctx.fillRect(0, 0, 1200, 720);
const small = prints(game.glassEtchings(S), D);
const place = (x, y, s, draw) => { ctx.save(); ctx.translate(x, y); ctx.scale(s, s); draw(); ctx.restore(); };
const ink = (scale, draw) => { const k = new game.Ink(11, scale); draw(k); ctx.save(); ctx.scale(1 / scale, 1 / scale); paintInk(ctx, k, '#231712'); ctx.restore(); };

game.DrinkMenu.drinks.forEach((drink, i) => {
  const x = 100 + (i % 6) * 200, y = 170 + Math.floor(i / 6) * 190;
  ctx.fillStyle = '#7FAE8F'; ctx.fillRect(x - 87, y - 138, 76, 142);
  place(x, y, S, () => new Pen(ctx, small).layer((p) => game.drawFinishedDrink(p, drink, S)));
});
game.Ingredient.allCases.forEach((jar, i) => {
  place(60 + i * 118, 430, 1, () => ink(1, (k) => game.etchJar(k, jar)));
  place(60 + i * 118, 510, 0.56, () => ink(0.56, (k) => game.etchJar(k, jar)));
});
[(k) => game.etchStar(k, 19, true), (k) => game.etchStar(k, 19, false), (k) => game.etchStar(k, 7.5, false), game.etchEye, game.etchCog, game.etchLock, game.etchBack, (k) => game.etchDrop(k, 14)]
  .forEach((draw, i) => place(60 + i * 118, 600, 1, () => ink(1, draw)));
const out = path.join(import.meta.dirname, 'out');
fs.mkdirSync(out, { recursive: true });
fs.writeFileSync(path.join(out, 'menu.png'), c.toBuffer('image/png'));
