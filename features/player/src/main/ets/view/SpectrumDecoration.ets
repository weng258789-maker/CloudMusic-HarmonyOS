import { AnimatorResult } from '@kit.ArkUI';
// Decorative rhythm bars, not a measured audio frequency spectrum.
@ComponentV2
export struct SpectrumDecoration {
  @Param playing: boolean = false;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private driver: AnimatorResult | null = null;
  private ready: boolean = false;
  aboutToAppear(): void {
    this.driver = this.getUIContext().createAnimator({ duration: 2400, easing: 'linear', delay: 0, fill: 'forwards', direction: 'normal', iterations: -1, begin: 0, end: Math.PI * 2 });
    this.driver.onFrame = (phase: number) => this.draw(phase);
    if (this.playing) { this.driver.play(); }
  }
  @Monitor('playing')
  private changed(): void { if (this.playing) { this.driver?.play(); } else { this.driver?.pause(); } }
  private draw(phase: number): void {
    if (!this.ready) { return; }
    this.ctx.clearRect(0, 0, 100, 20); this.ctx.fillStyle = '#78A886';
    for (let i = 0; i < 14; i++) { const height = 3 + Math.abs(Math.sin(phase + i * 0.7)) * 14; this.ctx.fillRect(i * 7, (20 - height) / 2, 3, height); }
  }
  aboutToDisappear(): void { this.ready = false; this.driver?.cancel(); this.driver = null; }
  build() { Canvas(this.ctx).width(100).height(20).onReady(() => { this.ready = true; this.draw(0); }) }
}
