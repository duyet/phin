// Draws the pictures of the website from the game's own art, into site/img.
// Usage: node site.mjs
import fs from 'node:fs';
import path from 'node:path';
import { createCanvas, game, Pen, prints, root } from './swift2js.mjs';

const out = path.join(root, 'site/img');
fs.mkdirSync(out, { recursive: true });
const save = (c, name) => fs.writeFileSync(path.join(out, name), c.toBuffer('image/webp', 90));
const { BrewStep } = game, D = 2;

// The phin at work, cut open on the left. The page carries the two colours on to its edges.
const W = 620, H = 1000;
const frame = new game.StageFrame(W, H, 0, 0);
const images = prints(game.stageEtchings(), D * frame.unit * frame.q);
const stage = new game.Stage(new game.BrewSession(game.DrinkMenu.drinks[0]));
const run = (time, until = () => false) => { for (let t = 0; t < time && !until(); t += 1 / 60) stage.step(1 / 60); };
run(1); stage.press(0, -300); run(9, () => stage.session.grounds >= 0.67); stage.release(); run(3);
stage.press(0, -300); run(4, () => stage.session.water > 0.2); stage.release(); run(4, () => stage.session.step === BrewStep.fill);
stage.press(0, -300); run(9, () => stage.session.water > 0.95); stage.release(); run(0.8);
stage.press(-126, 55); stage.release(); run(8);
run(3, () => stage.drops.length > 0 && stage.drops[0].y > -110);
const c = createCanvas(W * D, (Math.floor(H * game.barShare) - 4) * D), ctx = c.getContext('2d');
ctx.scale(D, D);
game.drawStage(new Pen(ctx, images), stage, frame, true);
save(c, 'drip.webp');

// The twelve drinks.
const S = 0.9, small = prints(game.glassEtchings(S), D);
for (const drink of game.DrinkMenu.drinks) {
  const g = createCanvas(170 * D, 236 * D), x = g.getContext('2d');
  x.scale(D, D); x.translate(85, 218); x.scale(S, S);
  new Pen(x, small).layer((p) => game.drawFinishedDrink(p, drink, S));
  save(g, `${drink.id}.webp`);
}
