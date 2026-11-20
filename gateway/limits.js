// In-process limits on requests that reach a paid provider. They bound request volume, not dollars:
// provider-console spend limits remain the real cost ceiling (see BUILD-003.md).
export class UsageLimiter {
  constructor({ perMinute, perDay, maxConcurrent }, now = () => Date.now()) {
    Object.assign(this, { perMinute, perDay, maxConcurrent, now });
    this.minute = { key: null, count: 0 };
    this.day = { key: null, count: 0 };
    this.active = 0;
  }

  /** Returns a release function, or { limited: code } when no provider call may start. */
  acquire() {
    if (this.active >= this.maxConcurrent) return { limited: 'too_many_concurrent' };
    const t = this.now();
    const minuteKey = Math.floor(t / 60_000);
    const dayKey = Math.floor(t / 86_400_000);
    if (this.minute.key !== minuteKey) this.minute = { key: minuteKey, count: 0 };
    if (this.day.key !== dayKey) this.day = { key: dayKey, count: 0 };
    if (this.day.count >= this.perDay) return { limited: 'daily_cap_reached' };
    if (this.minute.count >= this.perMinute) return { limited: 'rate_limited' };
    this.minute.count += 1;
    this.day.count += 1;
    this.active += 1;
    let released = false;
    return {
      release: () => {
        if (!released) { released = true; this.active -= 1; }
      },
    };
  }
}
