import { Playlist, Song, MusicDataSource, CoverArt, SongCell, PlayerService, ControlIcon } from '@cloud/commons';
import { HomeService } from '../service/HomeService';
@ComponentV2
export struct PlaylistPanel {
  @Param playlistId: number = 1;
  @Event onPlayer: () => void = () => {};
  @Local playlist: Playlist | null = null;
  @Local error: string = '';
  @Local loading: boolean = true;
  @Local breakpoint: string = 'xs';
  private source: MusicDataSource = new MusicDataSource();
  aboutToAppear(): void { this.load(); }
  private async load(): Promise<void> {
    this.loading = true;
    try { this.playlist = await HomeService.playlist(this.playlistId); this.source.reset(this.playlist.songs); this.error = ''; }
    catch (error) { this.error = (error as Error).message; }
    finally { this.loading = false; }
  }
  @Builder
  private detail() {
    if (this.playlist) {
      Column({ space: 16 }) {
        CoverArt({ source: this.playlist.coverUrl, edge: this.breakpoint === 'xs' ? 150 : 210, radius: 20 })
        Text('CLOUD MUSIC · 精选歌单').fontSize(10).letterSpacing(2).fontColor('#90B19A')
        Text(this.playlist.name).fontSize(25).fontWeight(FontWeight.Bold).fontColor('#F0F6EF').textAlign(TextAlign.Center)
        Text(this.playlist.description).fontSize(12).lineHeight(21).fontColor('#9CB4A3').textAlign(TextAlign.Center)
        Text(this.playlist.playCount > 0 ? (this.playlist.playCount / 10000).toFixed(1) + ' 万次聆听 · ' + this.playlist.songs.length + ' 首歌曲' : '本地歌单 · ' + this.playlist.songs.length + ' 首歌曲').fontSize(10).fontColor('#7E9C87')
        Button() { Row({ space: 8 }) { ControlIcon({ iconName: 'play', edge: 19, dark: true }); Text('播放全部').fontSize(15).fontWeight(FontWeight.Medium).fontColor('#153B25') } }.width('100%').height(46).backgroundColor('#B4E4C6').onClick(() => { if (this.playlist) { PlayerService.playQueue(this.playlist.songs); this.onPlayer(); } })
      }.padding(24).width('100%').backgroundColor('#1B3325').borderRadius(22)
    }
  }
  build() {
    Column() {
      if (this.loading) { LoadingProgress().width(36).height(36).color('#B7E2C7').margin(24) }
      if (this.error) { Text(this.error).fontColor('#EDB09A').padding(20); Button('重试').onClick(() => this.load()) }
      if (this.playlist) {
        GridRow({ columns: 12, gutter: 24, breakpoints: { value: ['600vp', '840vp'], reference: BreakpointsReference.WindowSize } }) {
          GridCol({ span: { xs: 12, sm: 5, md: 4 }, order: { xs: 0, sm: 1, md: 1 } }) {
            if (this.breakpoint !== 'xs') { this.detail() }
          }
          GridCol({ span: { xs: 12, sm: 7, md: 8 }, order: { xs: 1, sm: 0, md: 0 } }) {
            List() {
              if (this.breakpoint === 'xs') { ListItem() { this.detail() } }
              ListItem() { Text('歌曲列表').fontColor('#B4CEBC').fontSize(13).padding({ top: 24, bottom: 12 }) }
              LazyForEach(this.source, (song: Song, index: number) => {
                ListItem() { SongCell({ song: song, number: index + 1, onSelect: () => { if (this.playlist) { PlayerService.playQueue(this.playlist.songs, index); this.onPlayer(); } } }) }
              }, (song: Song) => song.id.toString())
            }.cachedCount(4).width('100%').height('100%').scrollBar(BarState.Off)
          }
        }.onBreakpointChange((value: string) => this.breakpoint = value).width('100%').height('100%')
      }
    }.padding({ left: 22, right: 22 }).width('100%').height('100%')
  }
}
