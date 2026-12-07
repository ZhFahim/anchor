const formatsByLocale = new Map<
  string,
  { day: Intl.DateTimeFormat; dayAndYear: Intl.DateTimeFormat }
>();

function formatsOf(locale: string) {
  let formats = formatsByLocale.get(locale);
  if (!formats) {
    formats = {
      day: new Intl.DateTimeFormat(locale, { month: "short", day: "numeric" }),
      dayAndYear: new Intl.DateTimeFormat(locale, {
        month: "short",
        day: "numeric",
        year: "numeric",
      }),
    };
    formatsByLocale.set(locale, formats);
  }
  return formats;
}

/** “Sep 22”, or “Sep 22, 2025” in another year. */
export function formatShortDate(
  date: Date,
  locale: string,
  now = new Date(),
): string {
  const formats = formatsOf(locale);
  return (
    date.getFullYear() === now.getFullYear() ? formats.day : formats.dayAndYear
  ).format(date);
}

/** Calendar days from `date` to `now`: 0 today, 1 yesterday. */
export function daysAgo(date: Date, now = new Date()): number {
  const startOfDay = (d: Date) =>
    new Date(d.getFullYear(), d.getMonth(), d.getDate()).getTime();
  return Math.round((startOfDay(now) - startOfDay(date)) / 86_400_000);
}
