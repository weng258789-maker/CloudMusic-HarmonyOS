export class Debouncer {
  private timer: number = -1;
  private delay: number;
  constructor(delay: number = 300) { this.delay = delay; }
  schedule(action: () => void): void {
    this.cancel();
    this.timer = setTimeout(() => { this.timer = -1; action(); }, this.delay);
  }
  cancel(): void { if (this.timer !== -1) { clearTimeout(this.timer); this.timer = -1; } }
}
