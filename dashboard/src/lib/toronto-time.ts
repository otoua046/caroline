const formatter = new Intl.DateTimeFormat('en-CA', {
  timeZone: 'America/Toronto',
  year: 'numeric',
  month: '2-digit',
  day: '2-digit',
  hour: '2-digit',
  minute: '2-digit',
  hourCycle: 'h23',
})

function localParts(instant: Date) {
  const parts = Object.fromEntries(formatter.formatToParts(instant).filter((part) => part.type !== 'literal').map((part) => [part.type, part.value]))
  return `${parts.year}-${parts.month}-${parts.day}T${parts.hour}:${parts.minute}`
}

/** Converts an HTML datetime-local value as a Toronto wall-clock time, not browser-local time. */
export function torontoLocalToIso(value: string) {
  if (!/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}$/.test(value)) throw new Error('Enter a valid Toronto date and time.')
  const [date, time] = value.split('T'); const [year, month, day] = date.split('-').map(Number); const [hour, minute] = time.split(':').map(Number)
  const utcWallClock = Date.UTC(year, month - 1, day, hour, minute)
  // Toronto has -04:00 (EDT) and -05:00 (EST). Match formatted wall-clock parts
  // to reject spring-forward gaps and fall-back ambiguities instead of guessing.
  const candidates = [4, 5].map((offsetHours) => new Date(utcWallClock + offsetHours * 60 * 60_000)).filter((candidate) => localParts(candidate) === value)
  if (candidates.length !== 1) throw new Error(candidates.length === 0 ? 'That Toronto time does not exist because of daylight saving time.' : 'That Toronto time is ambiguous because of daylight saving time.')
  return candidates[0].toISOString()
}
