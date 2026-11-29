// The travel agent: answers the player's questions from the game's own route
// planner, so it can only suggest journeys that really exist in the timetable.
// The game is paused while it is open. Questions are matched by keywords here;
// in the iOS app, Apple's on-device model can understand free-form questions
// and call these same functions as tools.

import * as G from './engine/game.js';
import { earliest, routeOptions } from './engine/planner.js';
import { legStatus } from './engine/events.js';
import { fmtTime, fmtDay, fmtDur, MIN, HOUR } from './engine/util.js';

const money = (n) => `£${Math.round(n).toLocaleString('en-GB')}`;
const plain = (s) => s.normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/ø/g, 'o').toLowerCase();
const WORD = { air: 'fly', rail: 'train', ferry: 'ferry' };

function when(g, cityId, ms) {
  const c = g.world.cities.get(cityId), today = fmtDay(G.here(g).tz, g.clock) === fmtDay(c.tz, ms);
  return `${today ? '' : `${fmtDay(c.tz, ms).slice(0, 3)} `}${fmtTime(c.tz, ms)}`;
}

/** Cities the player can actually travel to in this game, mentioned in the question. */
function mentioned(g, q) {
  const text = ` ${plain(q).replace(/[^a-z ]/g, ' ')} `;
  const found = [...g.world.cities.values()]
    .filter((c) => g.world.services.get(c.id).length && text.includes(` ${plain(c.name)} `))
    .map((c) => c.id);
  if (/\bhome\b/.test(text)) found.push(g.challenge.home);
  return [...new Set(found)];
}

const stillToStamp = (g) => G.stampCities(g).filter((t) => !g.collected.includes(t));

// ------------------------------------------------------------------ answers

function waysTo(g, cityId, style, statusOf) {
  const name = g.world.cities.get(cityId).name;
  if (cityId === g.city) return { text: `You are already in ${name}.` };
  const opts = routeOptions(g, statusOf).get(cityId) || [];
  if (!opts.length) return { text: `I can't find any way to ${name} from here in the next four days.` };
  const chosen = style ? opts.filter((o) => o.labels.includes(style)) : opts;
  const lines = (chosen.length ? chosen : opts).map((o) => {
    const path = o.legs.map((x) => `${WORD[x.leg.mode]} to ${g.world.cities.get(x.leg.to).name}`).join(', then ');
    const extras = [o.nights ? `${o.nights} hotel night${o.nights > 1 ? 's' : ''}` : '', o.legs.some((x) => x.leg.berth) ? 'sleeping on board' : '']
      .filter(Boolean).join(', ');
    return `${o.labels.join(' and ')}: ${path}. Leave ${when(g, g.city, o.legs[0].dep)}, arrive ${when(g, cityId, o.t)} `
      + `(${fmtDur((o.t - g.clock) / MIN)} from now), about ${money(o.money)}${extras ? `, ${extras}` : ''}.`;
  });
  const intro = style ? `The ${style.toLowerCase()} way to ${name}:` : `Here are the best ways to ${name}:`;
  return { text: [intro, ...lines].join('\n'), actions: [{ label: `Show ${name} on the Routes tab`, act: 'agentroutes', id: cityId }] };
}

/** The best order for the remaining stamps, then home, on today's timetable. */
function plan(g) {
  const ch = g.challenge, world = g.world, here = G.here(g);
  let t0 = g.clock, cost0 = 0, place0 = g.place, port0 = g.port;
  const todo = stillToStamp(g);
  if (todo.includes(g.city)) {
    t0 += ((g.place === 'airport' ? here.xfer : g.place === 'port' ? g.port.mins : 0) + G.RULES.dwell) * MIN;
    cost0 += G.visitPlan(g).cost;
    place0 = 'city'; port0 = null;
  }
  const rest = todo.filter((c) => c !== g.city);
  const perms = (a) => (a.length <= 1 ? [a] : a.flatMap((x, i) => perms([...a.slice(0, i), ...a.slice(i + 1)]).map((p) => [x, ...p])));
  let best = null;
  for (const order of perms(rest)) {
    let t = t0, cost = cost0, place = place0, port = port0, at = g.city, ok = true;
    for (const stop of [...order, ch.home]) {
      const r = earliest(world, at, place, t, stop, port);
      if (!r) { ok = false; break; }
      t = r.t; cost += r.cost; place = r.place; port = r.port; at = stop;
      if (stop === ch.home) break;
      const c = world.cities.get(stop);
      t += ((place === 'airport' ? c.xfer : place === 'port' ? port.mins : 0) + G.RULES.dwell) * MIN;
      cost += (place === 'airport' ? c.xferCost : place === 'port' ? port.cost : 0) + Math.round(8 * c.idx);
      place = 'city'; port = null;
    }
    if (!ok) continue;
    const nights = Math.max(0, Math.floor((t - g.clock + 2 * HOUR) / (24 * HOUR)));
    cost += nights * 90;
    if (!best || t < best.t) best = { t, cost, order, nights };
  }
  return best;
}

function homeInTime(g) {
  const ch = g.challenge, home = g.world.cities.get(ch.home), best = plan(g);
  if (!best) return { text: `I can't find a way to finish from here on the current timetable.` };
  const order = best.order.map((id) => g.world.cities.get(id).name);
  const route = order.length ? `${order.join(', then ')}, then home` : 'straight home';
  const arrive = `${fmtDay(home.tz, best.t)} ${fmtTime(home.tz, best.t)}`;
  const costLine = `It should cost about £${best.cost.toLocaleString('en-GB')}${best.nights ? `, including roughly ${best.nights} hotel night${best.nights > 1 ? 's' : ''}` : ''}, and you have £${G.remaining(g).toLocaleString('en-GB')} left.`;
  const strike = G.news(g).some((e) => e.type === 'strike' && e.to > g.clock) ? ' This plan uses the normal timetable, so check the news for strikes along the way.' : '';
  if (ch.untimed) return { text: `The quickest way to finish: ${route}, back in ${home.name} ${arrive}. ${costLine}${strike}` };
  const spare = (g.deadline - best.t) / MIN;
  const verdict = spare >= 0
    ? `Yes. Go ${route} and you'd be back in ${home.name} ${arrive}, with ${fmtDur(spare)} to spare.`
    : `It's very tight. The quickest plan, ${route}, gets you back ${arrive}, ${fmtDur(-spare)} after your deadline.`;
  return { text: `${verdict} ${costLine}${strike}` };
}

function sleepOnTheMove(g) {
  if (!g.world.modes.includes('rail') && !g.world.modes.includes('ferry')) {
    return { text: `There are no sleeper trains or night ferries on a flying journey, so a night stop means a hotel. Here that's about ${money(G.hotelCost(g).total)}.` };
  }
  const rows = [...G.board(g).filter((r) => r.bookable || r.tight), ...G.tomorrow(g)].filter((r) => r.leg.berth && r.status !== 'cancelled').slice(0, 4);
  if (!rows.length) return { text: `Nothing with a berth leaves ${G.here(g).name} today or tomorrow. A hotel here costs about ${money(G.hotelCost(g).total)}.` };
  return { text: [`Departures from ${G.here(g).name} where you sleep on board (no hotel needed):`, ...rows.map((r) =>
    `${when(g, g.city, r.dep)} ${r.leg.sleeper ? 'sleeper train' : 'night ferry'} to ${g.world.cities.get(r.leg.to).name}, arriving ${when(g, r.leg.to, r.arr)}, ${money(r.leg.fare)} with the berth.`)].join('\n') };
}

function newsSummary(g) {
  const items = G.news(g);
  if (!items.length) return { text: 'Nothing to report: no strikes or storms announced so far.' };
  return { text: ['Here is what has been announced:', ...items.map((e) => e.text)].join('\n') };
}

function budget(g) {
  const todo = stillToStamp(g).length;
  return { text: `You have spent ${money(g.spent)} and have ${money(G.remaining(g))} left, with ${todo} stamp${todo === 1 ? '' : 's'} to go. A night here would cost about ${money(G.hotelCost(g).total)}. Ask "can I make it home in time?" for the cost of finishing.` };
}

// ------------------------------------------------------------------ the conversation

export function suggestions(g) {
  const next = stillToStamp(g).find((c) => c !== g.city) || g.challenge.home;
  const name = g.world.cities.get(next).name;
  return [
    `How do I get to ${name}?`,
    `Cheapest way to ${name}?`,
    'Can I make it home in time?',
    'Where can I sleep on the move?',
    "What's in the news?",
    'How is my money?',
  ];
}

export function greeting(g) {
  return `Hello! The game is paused while we talk, so take your time. You're in ${G.here(g).name} at ${fmtTime(G.here(g).tz, g.clock)}. Ask me how to reach a city, the cheapest or fastest way, whether you can still make it home, or about the news.`;
}

export function answer(g, question) {
  const statusOf = (leg) => legStatus(g.events, leg, g.world, g.seed, g.clock);
  const q = plain(question), cities = mentioned(g, question);
  const homeQ = /\b(home|in time|make it|finish|order|plan)\b/.test(q) && !cities.some((c) => c !== g.challenge.home);
  if (/sleep|overnight|night train|sleeper|berth/.test(q)) return sleepOnTheMove(g);
  if (/news|strike|storm|weather|delay|closed|closure/.test(q)) return newsSummary(g);
  if (/money|budget|afford|spent|cost so far/.test(q) && !cities.length) return budget(g);
  if (homeQ) return homeInTime(g);
  if (cities.length) {
    const style = /cheap|budget|least|lowest/.test(q) ? 'Cheapest' : /fast|quick|soon|earliest/.test(q) ? 'Fastest' : /value/.test(q) ? 'Best value' : null;
    return waysTo(g, cities[0], style, statusOf);
  }
  return { text: "Sorry, I didn't catch that. Try one of the questions below, or name a city, for example \"cheapest way to Rome\"." };
}
