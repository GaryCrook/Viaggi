// The travel diary: a short day-by-day account of a journey, written from what
// actually happened (the story the game records as you play). It is built from
// templates with varied wording, so it works offline and costs nothing. In the
// iOS app, Apple's on-device model can polish the same notes into freer prose.

import { local, fmtTime, fmtDay, fmtDur, hash, HOUR } from './engine/util.js';

const pick = (options, key) => options[hash(key) % options.length];
const money = (n) => `£${Math.round(n).toLocaleString('en-GB')}`;
const lowerFirst = (s) => s.charAt(0).toLowerCase() + s.slice(1);

function sentence(e, cityName, postcards, n) {
  const key = `${e.type}|${e.t}|${n}`;
  switch (e.type) {
    case 'start':
      return pick([
        `Set off from ${cityName(e.city)} at ${fmtTime(e.tz, e.t)} with ${money(e.budget)} and ${e.targets} stamps to collect.`,
        `Left ${cityName(e.city)} at ${fmtTime(e.tz, e.t)}: ${e.targets} cities to reach and ${money(e.budget)} to do it with.`,
      ], key);
    case 'leg': {
      const to = cityName(e.to), at = fmtTime(e.toTz, e.arr);
      if (e.diverted) return `Flew ${e.no} towards ${cityName(e.planned)}, but the airport was closed and we were diverted to ${to}.`;
      if (e.sleeper) return pick([`Boarded the night train to ${to} and slept in a berth, arriving at ${at}.`, `Took the ${e.carrier} sleeper to ${to}; woke up there at ${at}.`], key);
      if (e.mode === 'ferry' && e.berth) return pick([`Sailed overnight to ${to} with a cabin of my own, docking at ${at}.`, `Caught the ${e.carrier} night boat to ${to} and slept at sea.`], key);
      const run = e.tight ? pick(['Ran for it and ', 'Made it through the gate with seconds to spare and ', 'Sprinted for the departure and '], `${key}r`) : '';
      const how = e.mode === 'air'
        ? pick([`caught ${e.no} to ${to}, landing at ${at}`, `flew ${e.carrier} to ${to}, arriving ${at}`, `took ${e.no} to ${to} (${fmtDur(e.durMin)})`], key)
        : e.mode === 'rail'
          ? pick([`took the ${e.carrier} train to ${to}, arriving ${at}`, `rode the train to ${to}, in at ${at}`], key)
          : pick([`crossed by ${e.carrier} ferry to ${to}, arriving ${at}`, `took the boat to ${to}`], key);
      const text = run + how;
      return `${text.charAt(0).toUpperCase()}${text.slice(1)}${e.rebooked ? ' on the flexible ticket' : ''}.`;
    }
    case 'missed':
      return `Missed ${e.no} to ${cityName(e.to)} by a whisker. ${e.flex ? 'The flexible ticket saved the day.' : `There went ${money(e.fare)}.`}`;
    case 'stamp': {
      const fact = postcards[e.city];
      return `${pick([`Got my passport stamped in ${cityName(e.city)}.`, `Stamp number ${e.count} collected in ${cityName(e.city)}.`, `Into ${cityName(e.city)} for the passport stamp.`], key)}${e.jam ? ' The traffic into town was dreadful.' : ''}${fact ? ` ${fact}` : ''}`;
    }
    case 'hotel':
      return pick([`Spent the night in ${cityName(e.city)} (${money(e.cost)} for the room and meals).`, `Checked into a hotel in ${cityName(e.city)} for the night.`], key);
    case 'news':
      return `Heard that ${lowerFirst(e.text)}`;
    case 'left':
      return `Left ${cityName(e.city)} without the stamp. I will have to go back.`;
    case 'end':
      return e.over === 'won'
        ? pick([`Home in ${cityName(e.city)} with a full passport, ${fmtDur(e.hours * 60)} after setting off, with ${money(e.left)} to spare.`, `Back in ${cityName(e.city)}: every stamp collected in ${fmtDur(e.hours * 60)}.`], key)
        : e.over === 'timeout' ? `Ran out of time in ${cityName(e.city)} with ${e.stamps} of ${e.targets} stamps.`
          : e.over === 'broke' ? `Ran out of money in ${cityName(e.city)}. A long walk home.`
            : `Called the journey off in ${cityName(e.city)}.`;
    default:
      return '';
  }
}

/** Builds the diary: [{ title, lines }] for each local day of the journey. */
export function buildDiary(story, { cityName, postcards }) {
  const days = [];
  let dayKey = null, n = 0;
  const start = story.find((e) => e.type === 'start');
  for (const e of story) {
    const p = local(e.tz, e.t), key = `${p.y}-${p.m}-${p.d}`;
    if (key !== dayKey) {
      dayKey = key;
      const number = start ? Math.floor((e.t - start.t) / (24 * HOUR)) + 1 : days.length + 1;
      days.push({ title: `Day ${Math.max(number, days.length + 1)} · ${fmtDay(e.tz, e.t)}`, lines: [] });
    }
    const line = sentence(e, cityName, postcards, n++);
    if (line) days.at(-1).lines.push(line);
  }
  return days;
}

export const diaryText = (title, days) =>
  [title, '', ...days.flatMap((d) => [d.title, ...d.lines, ''])].join('\n').trim();
