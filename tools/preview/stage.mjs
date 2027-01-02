// Plays a cup from start to finish and saves a picture of each step to out/.
// Usage: node stage.mjs [drink id] [width] [height]
import fs from 'node:fs';
import path from 'node:path';
import { createCanvas, game, picture, prints } from './swift2js.mjs';

const [id = 'sua-da', w = '390', h = '844'] = process.argv.slice(2);
const [W, H] = [Number(w), Number(h)], SCALE = 2;
const out = path.join(import.meta.dirname, 'out');
fs.mkdirSync(out, { recursive: true });

const drink = game.DrinkMenu.drinks.find((d) => d.id === id) ?? null;
const frame = new game.StageFrame(W, H, H > 800 ? 34 : 0, 116 * Math.min(1.35, Math.max(1, Math.min(W / 390, H / 844))));
const images = prints(game.stageEtchings(), SCALE * frame.unit * frame.q);
const stage = new game.Stage(new game.BrewSession(drink));
const draw = picture(images, stage, frame, true);
let seconds = 0, shots = 0;

function shot(name) {
  const c = createCanvas(W * SCALE, H * SCALE), ctx = c.getContext('2d');
  ctx.scale(SCALE, SCALE);
  draw(ctx);
  // The dark bar with the hint is SwiftUI in the app.
  if (stage.session.step !== game.BrewStep.served) { ctx.fillStyle = '#231712'; ctx.fillRect(0, H * game.barShare, W, H); }
  fs.writeFileSync(path.join(out, `${id}-${W}-${String(++shots).padStart(2, '0')}-${name}.png`), c.toBuffer('image/png'));
}
function run(time, until = () => false) {
  for (let t = 0; t < time && !until(); t += 1 / 60) { stage.step(1 / 60); seconds += 1 / 60; }
}
const { BrewStep } = game, at = (step) => () => stage.session.step === step;

run(1);
stage.press(0, -300); run(0.9); shot('scoop');
run(9, () => stage.session.grounds >= stage.session.groundsGoal - 0.03); stage.release();
run(3, at(BrewStep.bloom));
run(1); stage.press(0, -300); run(4, () => stage.session.water > 0.2); shot('bloom'); stage.release();
run(4, at(BrewStep.fill));
stage.press(0, -300); run(9, () => stage.session.water > 0.93); shot('fill'); stage.release();
run(0.8); shot('filled');
stage.press(-126, 55); stage.release(); run(0.25); shot('lid'); run(3.75); shot('drip'); run(3); shot('drops');
run(30, at(BrewStep.add)); run(0.7); shot('lift'); run(1); shot('dripped');
for (const item of drink ? drink.ingredients : game.Ingredient.allCases) { stage.add(item); run(0.85); shot(`add-${item}`); }
run(30, () => !stage.busyPouring);
if (!drink) stage.finishAdding(true);
run(3, () => stage.session.step !== BrewStep.add);
if (stage.session.step === BrewStep.stir) {
  stage.press(0, -100);
  for (let i = 0; i < 400 && stage.session.step === BrewStep.stir; i++) {
    stage.drag(Math.cos(i / 6) * 40, -100 + Math.sin(i / 6) * 40); run(1 / 60);
    if (i === 45) shot('stir');
  }
  stage.release();
}
run(3); shot('served');
const s = stage.session;
console.log(`${id}: ${seconds.toFixed(1)} s, grounds ${s.grounds.toFixed(2)}, water ${s.water.toFixed(2)}, bloomed ${s.bloomed}, spill ${s.spill.toFixed(2)}, step ${s.step}`);
