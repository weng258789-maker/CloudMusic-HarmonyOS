import { image } from '@kit.ImageKit';
import { http } from '@kit.NetworkKit';
import { AnimatorResult } from '@kit.ArkUI';
import { AppContext } from '@cloud/commons';
@ComponentV2
export struct DiscCanvas {
  @Param coverUrl: string = '';
  @Param playing: boolean = false;
  @Param edge: number = 280;
  @Local angle: number = 0;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private cover: image.PixelMap | null = null;
  private discAnimator: AnimatorResult | null = null;
  private ready: boolean = false;
  private revision: number = 0;
  aboutToAppear(): void {
    this.discAnimator = this.getUIContext().createAnimator({ duration: 16000, easing: 'linear', delay: 0, fill: 'forwards', direction: 'normal', iterations: -1, begin: 0, end: 360 });
    this.discAnimator.onFrame = (angle: number) => this.angle = angle;
    if (this.playing) { this.discAnimator.play(); }
  }
  @Monitor('playing')
  private playingChanged(): void { if (this.playing) { this.discAnimator?.play(); } else { this.discAnimator?.pause(); } }
  @Monitor('coverUrl')
  private coverChanged(): void { if (this.ready) { this.load(); } }
  private async load(): Promise<void> {
    const revision = ++this.revision;
    const oldCover = this.cover; this.cover = null; oldCover?.release(); this.draw();
    const req = http.createHttp();
    let source: image.ImageSource | null = null;
    try {
      let bytes: ArrayBuffer;
      if (this.coverUrl.startsWith('https://')) {
        const response = await req.request(this.coverUrl, { expectDataType: http.HttpDataType.ARRAY_BUFFER, connectTimeout: 8000, readTimeout: 10000 });
        if (response.responseCode !== 200) { return; }
        bytes = response.result as ArrayBuffer;
      } else { const data = await AppContext.context.resourceManager.getRawFileContent(this.coverUrl); bytes = data.buffer as ArrayBuffer; }
      source = image.createImageSource(bytes);
      const cover = await source.createPixelMap({ desiredSize: { width: 320, height: 320 } });
      if (revision !== this.revision || !this.ready) { cover.release(); return; }
      this.cover = cover; this.draw();
    } catch (_) { if (revision === this.revision && this.ready) { this.draw(); } }
    finally { source?.release(); req.destroy(); }
  }
  private draw(): void {
    if (!this.ready) { return; }
    const c = this.ctx; const center = 140;
    c.clearRect(0, 0, this.edge, this.edge);
    // Scale the drawing inside its actual layout bounds, keeping rotation centered.
    c.save(); c.scale(this.edge / 280, this.edge / 280);
    c.beginPath(); c.arc(center, center, 136, 0, Math.PI * 2); c.fillStyle = '#14221C'; c.fill();
    for (let radius = 92; radius <= 132; radius += 5) {
      c.beginPath(); c.arc(center, center, radius, 0, Math.PI * 2); c.strokeStyle = '#2E3F34'; c.lineWidth = 0.7; c.stroke();
    }
    c.save(); c.beginPath(); c.arc(center, center, 88, 0, Math.PI * 2); c.clip();
    if (this.cover) { c.drawImage(this.cover, 52, 52, 176, 176); }
    else {
      const gradient = c.createLinearGradient(52, 52, 228, 228); gradient.addColorStop(0, '#D4B391'); gradient.addColorStop(1, '#477F6F');
      c.fillStyle = gradient; c.fillRect(52, 52, 176, 176);
      c.beginPath(); c.arc(176, 105, 32, 0, Math.PI * 2); c.fillStyle = '#F2D2A6'; c.fill();
    }
    c.restore();
    c.beginPath(); c.arc(140, 140, 9, 0, Math.PI * 2); c.fillStyle = '#D8E3D6'; c.fill();
    c.beginPath(); c.arc(140, 140, 4, 0, Math.PI * 2); c.fillStyle = '#223C2E'; c.fill();
    c.beginPath(); c.arc(99, 80, 34, 0, Math.PI * 2); c.fillStyle = 'rgba(255,255,255,0.07)'; c.fill();
    c.restore();
  }
  aboutToDisappear(): void { this.ready = false; ++this.revision; this.discAnimator?.cancel(); this.discAnimator = null; this.cover?.release(); this.cover = null; }
  build() {
    Canvas(this.ctx).width(this.edge).height(this.edge).rotate({ angle: this.angle, centerX: '50%', centerY: '50%' })
      .onReady(() => { this.ready = true; this.load(); })
      .onAreaChange(() => this.draw())
  }
}
