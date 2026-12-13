import { Song, MusicDataSource, SongCell, PlayerService, Debouncer } from '@cloud/commons';
import { HomeService } from '../service/HomeService';
import { LengthMetrics } from '@kit.ArkUI';
@ComponentV2
export struct SearchPanel {
  @Event onPlayer: () => void = () => {};
  @Event onPlaylist: (id: number) => void = () => {};
  @Local keyword: string = '';
  @Local results: Song[] = [];
  @Local loading: boolean = false;
  @Local error: string = '';
  @Local hasMore: boolean = false;
  @Local searched: boolean = false;
  private debounce: Debouncer = new Debouncer(300);
  private sequence: number = 0;
  private page: number = 0;
  private source: MusicDataSource = new MusicDataSource();
  private change(keyword: string): void {
    this.keyword = keyword; ++this.sequence;
    this.debounce.cancel();
    this.results = []; this.source.reset([]); this.page = 0; this.hasMore = false; this.searched = false; this.error = ''; this.loading = false;
    if (keyword.trim()) { this.debounce.schedule(() => { this.search(false); }); }
  }
  private async search(more: boolean): Promise<void> {
    if (!this.keyword.trim() || this.loading || (more && !this.hasMore)) { return; }
    const sequence = this.sequence; const nextPage = more ? this.page + 1 : 1;
    this.loading = true; this.error = '';
    try {
      const result = await HomeService.search(this.keyword.trim(), nextPage);
      if (sequence !== this.sequence) { return; }
      this.results = more ? this.results.concat(result.list) : result.list;
      this.source.reset(this.results); this.page = nextPage; this.hasMore = result.hasMore; this.searched = true;
    } catch (error) { if (sequence === this.sequence) { this.error = (error as Error).message; } }
    finally { if (sequence === this.sequence) { this.loading = false; } }
  }
  aboutToDisappear(): void { ++this.sequence; this.debounce.cancel(); }
  build() {
    Column({ space: 20 }) {
      Text('寻找你的下一首').fontColor('#EFF6F0').fontSize(28).fontWeight(FontWeight.Bold).width('100%')
      Search({ value: this.keyword, placeholder: '搜索歌曲、歌手' }).height(48).backgroundColor('#20382B').fontColor('#DAECDF').placeholderColor('#829D8D').onChange((value: string) => this.change(value))
      if (!this.keyword.trim()) {
        Column({ space: 18 }) {
          Text('从这些声音开始').fontColor('#8EA595').fontSize(12).width('100%')
          Flex({ wrap: FlexWrap.Wrap, space: { main: LengthMetrics.vp(10), cross: LengthMetrics.vp(10) } }) {
            ForEach(['日落', '海岸', '雨', '月光', '云间'], (keyword: string) => { Button(keyword).fontSize(12).fontColor('#B5D8C3').backgroundColor('#213D2C').onClick(() => this.change(keyword)) })
          }
          Text('也可以从喜欢的歌单发现好音乐').fontColor('#78917F').fontSize(12).margin({ top: 20 })
          Button('浏览精选歌单  →').backgroundColor('#2B4936').fontColor('#C6E3D0').onClick(() => this.onPlaylist(1))
        }.width('100%').alignItems(HorizontalAlign.Start)
      }
      if (this.error) { Text(this.error).fontColor('#EFAB97').fontSize(12); Button('重试').onClick(() => this.search(this.page > 0)) }
      if (this.searched && this.results.length === 0) { Text('还没有找到相关音乐，换个关键词试试').fontColor('#9BB3A3').fontSize(13) }
      List() {
        LazyForEach(this.source, (song: Song, index: number) => {
          ListItem() { SongCell({ song: song, onSelect: () => { PlayerService.playQueue(this.results, index); this.onPlayer(); } }) }
        }, (song: Song) => song.id.toString())
        if (this.loading) { ListItem() { LoadingProgress().width(32).height(32).color('#A8DDBD') } }
        if (this.hasMore && !this.loading) { ListItem() { Button('加载更多').backgroundColor(Color.Transparent).fontColor('#B5D8C3').onClick(() => this.search(true)) } }
        if (this.searched && !this.hasMore && this.results.length > 0) { ListItem() { Text('已展示全部结果').fontSize(11).fontColor('#6F8978').padding(18) } }
      }.layoutWeight(1).width('100%').cachedCount(4).onReachEnd(() => this.search(true))
    }.padding({ left: 22, right: 22, top: 22 }).width('100%').height('100%')
  }
}
