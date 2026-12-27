/**
 * Turns plain `YYYY-MM-DD` filter dates into the instants that bound that day
 * in a given time zone. Without this, "27 December" means the UTC day, so an
 * expense recorded at 02:00 in India lands under the 26th.
 *
 * Pure, and dependency-free: the zone database comes from `Intl`.
 */
const DAY_MS = 24 * 60 * 60 * 1000;

export const isValidTimeZone = (timeZone) => {
  try {
    new Intl.DateTimeFormat('en-US', { timeZone });
    return true;
  } catch {
    return false;
  }
};

const partsFormatter = (timeZone) =>
  new Intl.DateTimeFormat('en-US', {
    timeZone,
    hourCycle: 'h23',
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
    hour: '2-digit',
    minute: '2-digit',
    second: '2-digit',
  });

/** How far the zone's wall clock is ahead of UTC at a given instant. */
const offsetAt = (instantMs, timeZone) => {
  const parts = Object.fromEntries(
    partsFormatter(timeZone)
      .formatToParts(new Date(instantMs))
      .map((part) => [part.type, part.value]),
  );

  const wallClock = Date.UTC(
    Number(parts.year),
    Number(parts.month) - 1,
    Number(parts.day),
    Number(parts.hour),
    Number(parts.minute),
    Number(parts.second),
  );

  return wallClock - instantMs;
};

/**
 * The instant at which a wall-clock reading occurs in a zone. The offset itself
 * depends on the instant, so the guess is corrected twice: once to land in the
 * right neighbourhood and once more to settle a daylight-saving boundary.
 */
const instantForWallClock = (wallClockMs, timeZone) => {
  let instant = wallClockMs;
  for (let pass = 0; pass < 2; pass += 1) {
    instant = wallClockMs - offsetAt(instant, timeZone);
  }
  return new Date(instant);
};

const wallClockOf = (date) => {
  const [year, month, day] = date.split('-').map(Number);
  return Date.UTC(year, month - 1, day);
};

/**
 * `from` and `to` are inclusive calendar days. The upper bound is the start of
 * the day after `to`, so `$lt` needs no 23:59:59.999 fudge.
 */
export const zonedDayRange = ({ from, to, timeZone = 'UTC' }) => {
  const range = {};
  if (from) range.$gte = instantForWallClock(wallClockOf(from), timeZone);
  if (to) range.$lt = instantForWallClock(wallClockOf(to) + DAY_MS, timeZone);
  return range;
};
