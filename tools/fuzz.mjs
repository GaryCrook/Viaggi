// Stress test: plays many games with random choices (including running for
// departures, flexible tickets, refunds, stamps, hotels and quitting) and checks
// that the rules never break: no crashes, money and time always sensible.
//   node tools/fuzz.mjs [games per journey]
import { EUROPE } from '../src/data/europe.js';
import { CHALLENGES, TRAINING, dailyChallenge } from '../src/data/challenges.js';
import { createWorld } from '../src/engine/world.js';
import * as G from '../src/engine/game.js';
import { rand } from '../src/engine/util.js';

const per = Number(process.argv[2] || 40);
const problems = [];
const check = (ok, what, g) => { if (!ok) problems.push(`${g.challenge.id} ${g.seed}: ${what}`); };
const journeys = [...CHALLENGES, TRAINING, dailyChallenge(createWorld(EUROPE)), { ...CHALLENGES[0], untimed: true, id: 'dash-free' }];
let moves = 0;

for (const ch of journeys) {
  const world = createWorld(EUROPE, ch.modes, ch);
  for (let n = 0; n < per; n++) {
    const seed = `fuzz${n}`, r = (k) => rand(`${seed}|${k}|${moves}`);
    const g = G.newGame(world, ch, seed);
    g.tickets = g.offer.filter((_, i) => r(`keep${i}`) < 0.6);
    for (let i = 0; i < 400 && !g.over; i++) {
      moves++;
      const clock = g.clock, spent = g.spent;
      try {
        if (G.stranded(g)) { g.over = 'broke'; break; }
        const plan = G.visitPlan(g), rows = G.board(g);
        const choices = rows.filter((x) => x.bookable || x.tight);
        const roll = r('what');
        if (!plan.why && roll < 0.5) G.visit(g);
        else if (choices.length && roll < 0.93 && !G.isNight(g)) {
          const row = choices[Math.floor(r('pick') * choices.length)];
          const flex = !!row.tight && row.flexTotal <= G.remaining(g) && r('flex') < 0.5;
          const out = G.book(g, row, { flex });
          if (out.missed && flex) {
            const next = G.board(g).find((x) => x.leg.to === row.leg.to && x.bookable && x.total - out.credit <= G.remaining(g));
            if (next && r('rebook') < 0.7) G.book(g, next, { credit: out.credit }); else G.refund(g, out.credit);
          }
        } else if (r('quit') < 0.01) g.over = 'quit';
        else G.sleep(g);
      } catch (e) { check(false, `crash: ${e.stack.split('\n').slice(0, 2).join(' ')}`, g); break; }
      check(Number.isFinite(g.clock) && g.clock >= clock, `clock went backwards or broke (${clock} -> ${g.clock})`, g);
      check(Number.isInteger(g.spent), `spent is not a whole number (${g.spent})`, g);
      check(g.spent >= 0, `spent below zero (${g.spent})`, g);
      check(g.spent <= g.challenge.budget || g.spent === spent, `spent beyond the budget (${g.spent} of ${g.challenge.budget})`, g);
      check(!!world.cities.get(g.city), `in an unknown city ${g.city}`, g);
      check(g.place !== 'port' || g.port, 'at a port with no port details', g);
      check(new Set(g.collected).size === g.collected.length, 'a stamp was collected twice', g);
    }
    try {
      const s = G.score(g);
      check(Number.isFinite(s.points) || ch.untimed, `score is not a number (${s.points})`, g);
      check(['won', 'timeout', 'broke', 'quit', null].includes(g.over), `odd ending ${g.over}`, g);
    } catch (e) { check(false, `score crashed: ${e.message}`, g); }
  }
}
console.log(`${journeys.length} journeys × ${per} games, ${moves} moves`);
console.log(problems.length ? [...new Set(problems)].slice(0, 25).join('\n') : 'no problems found');
