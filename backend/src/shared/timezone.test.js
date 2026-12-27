import { describe, expect, it } from 'vitest';
import { isValidTimeZone, zonedDayRange } from './timezone.js';

const iso = (value) => value.toISOString();

describe('zonedDayRange', () => {
  it('treats a bare date as a UTC day when no zone is given', () => {
    const range = zonedDayRange({ from: '2026-12-27', to: '2026-12-27' });

    expect(iso(range.$gte)).toBe('2026-12-27T00:00:00.000Z');
    expect(iso(range.$lt)).toBe('2026-12-28T00:00:00.000Z');
  });

  it('shifts an India day by five and a half hours', () => {
    const range = zonedDayRange({ from: '2026-12-27', to: '2026-12-27', timeZone: 'Asia/Kolkata' });

    expect(iso(range.$gte)).toBe('2026-12-26T18:30:00.000Z');
    expect(iso(range.$lt)).toBe('2026-12-27T18:30:00.000Z');
  });

  it('puts an expense at 02:00 India time on the right day', () => {
    // 2026-12-27T02:00 IST is 2026-12-26T20:30Z, which a UTC day filter would
    // report under the 26th. This is API_GAPS.md B5.
    const recordedAt = new Date('2026-12-26T20:30:00.000Z');

    const utcDay = zonedDayRange({ from: '2026-12-27', to: '2026-12-27' });
    expect(recordedAt >= utcDay.$gte).toBe(false);

    const istDay = zonedDayRange({
      from: '2026-12-27',
      to: '2026-12-27',
      timeZone: 'Asia/Kolkata',
    });
    expect(recordedAt >= istDay.$gte && recordedAt < istDay.$lt).toBe(true);
  });

  it('handles only a lower or only an upper bound', () => {
    expect(Object.keys(zonedDayRange({ from: '2026-12-26' }))).toEqual(['$gte']);
    expect(Object.keys(zonedDayRange({ to: '2026-12-26' }))).toEqual(['$lt']);
    expect(zonedDayRange({})).toEqual({});
  });

  it('follows daylight saving, so the same date differs by season', () => {
    const winter = zonedDayRange({ from: '2026-01-15', timeZone: 'America/New_York' });
    const summer = zonedDayRange({ from: '2026-07-15', timeZone: 'America/New_York' });

    expect(iso(winter.$gte)).toBe('2026-01-15T05:00:00.000Z');
    expect(iso(summer.$gte)).toBe('2026-07-15T04:00:00.000Z');
  });

  it('is right on the day the clocks go forward', () => {
    // US clocks jump 02:00 to 03:00 on 8 March 2026; midnight is unaffected.
    const range = zonedDayRange({
      from: '2026-03-08',
      to: '2026-03-08',
      timeZone: 'America/New_York',
    });

    expect(iso(range.$gte)).toBe('2026-03-08T05:00:00.000Z');
    expect(iso(range.$lt)).toBe('2026-03-09T04:00:00.000Z');
  });

  it('works for a zone behind and a zone far ahead', () => {
    expect(iso(zonedDayRange({ from: '2026-12-27', timeZone: 'Pacific/Kiritimati' }).$gte)).toBe(
      '2026-12-26T10:00:00.000Z',
    );
    expect(iso(zonedDayRange({ from: '2026-12-27', timeZone: 'Pacific/Midway' }).$gte)).toBe(
      '2026-12-27T11:00:00.000Z',
    );
  });

  it('copes with a half-hour and a three-quarter-hour zone', () => {
    expect(iso(zonedDayRange({ from: '2026-12-27', timeZone: 'Asia/Kathmandu' }).$gte)).toBe(
      '2026-12-26T18:15:00.000Z',
    );
    expect(iso(zonedDayRange({ from: '2026-12-27', timeZone: 'Australia/Eucla' }).$gte)).toBe(
      '2026-12-26T15:15:00.000Z',
    );
  });
});

describe('isValidTimeZone', () => {
  it.each(['UTC', 'Asia/Kolkata', 'America/New_York', 'Europe/London'])('accepts %s', (zone) => {
    expect(isValidTimeZone(zone)).toBe(true);
  });

  it.each(['Mars/Olympus', 'Asia/Nowhere', '', 'not a zone', '../../etc/passwd'])(
    'refuses %p',
    (zone) => {
      expect(isValidTimeZone(zone)).toBe(false);
    },
  );
});
