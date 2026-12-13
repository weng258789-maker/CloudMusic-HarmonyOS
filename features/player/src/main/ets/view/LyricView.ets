import { LyricLine, PlayerStore, playerStore, LrcParser, HttpService, session } from '@cloud/commons';
interface LyricResponse { lrc: string; }
@ComponentV2
export struct LyricView {
  @Param store: PlayerStore = playerStore;
  @Local lines: LyricLine[] = [];
  @Local active: number = -1;
  @Local error: string = '';
  @Local automatic: boolean = false;
  private scroller: Scroller = new Scroller();
  private revision: number = 0;
  private scrollTimer: number = -1;
  aboutToAppear(): void { this.load(); }
  @Monitor('store.current')
  private songChanged(): void { this.load(); }
  private async load(): Promise<void> {
    const revision = ++this.revision; const song = this.store.current;
    if (this.scrollTimer >= 0) { clearTimeout(this.scrollTimer); this.scrollTimer = -1; }
    this.lines = []; this.active = -1; this.error = ''; this.automatic = false;
    if (!song) { return; }
    try {
      let text = song.lrc || '';
      if (!text && !session.demo) { text = (await HttpService.get<LyricResponse>('/song/' + song.id + '/lyric')).lrc; }
      if (revision !== this.revision) { return; }
      this.automatic = text.includes('[re:local-asr-v2]');
      this.lines = LrcParser.parse(text); this.update();
    } catch (_) { if (revision === this.revision) { this.error = '歌词暂时不可用'; } }
  }
  @Monitor('store.positionMs')
  private update(): void {
    const index = LrcParser.indexAt(this.lines, this.store.positionMs);
    if (index !== this.active) {
      this.active = index;
      if (this.scrollTimer >= 0) { clearTimeout(this.scrollTimer); }
      if (index >= 0) {
        const revision = this.revision;
        this.scrollTimer = setTimeout(() => {
          this.scrollTimer = -1;
          if (revision === this.revision && this.active === index) {
            this.scroller.scrollToIndex(index, true, ScrollAlign.CENTER);
          }
        }, 60);
      }
    }
  }
  aboutToDisappear(): void {
    ++this.revision;
    if (this.scrollTimer >= 0) { clearTimeout(this.scrollTimer); this.scrollTimer = -1; }
  }
  build() {
    Column() {
      if (this.automatic) {
        Text('自动识别 · 可能有误').fontSize(12).fontColor('#C4D7A4').padding({ top: 12, bottom: 8 }).width('100%').textAlign(TextAlign.Center)
      }
      if (this.lines.length === 0) {
        Text(this.error || (this.automatic ? '未能识别出歌词' : '暂无同步歌词')).fontSize(15).fontColor('#9CB8A5').width('100%').layoutWeight(1).textAlign(TextAlign.Center)
      } else {
        List({ scroller: this.scroller, space: 18 }) {
          ForEach(this.lines, (line: LyricLine, index: number) => {
            ListItem() { Text(line.text).fontSize(index === this.active ? 21 : 15).fontWeight(index === this.active ? FontWeight.Bold : FontWeight.Normal).fontColor(index === this.active ? '#D3EFCB' : '#7C9984').lineHeight(30).textAlign(TextAlign.Center).width('100%').padding({ left: 16, right: 16 }) }
          }, (line: LyricLine, index: number) => line.timeMs + ':' + index)
        }.width('100%').layoutWeight(1).padding({ top: 32, bottom: 40 }).scrollBar(BarState.Off)
      }
    }.width('100%').height('100%')
  }
}
