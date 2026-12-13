import { HomeData, Song, Playlist, Banner, CoverArt, PlayerService, session } from '@cloud/commons';
import { HomeService } from '../service/HomeService';
import { PlaylistDataSource } from '../viewmodel/PlaylistDataSource';
@ComponentV2
export struct HomePanel {
  @Event onPlaylist: (id: number) => void = () => {};
  @Event onPlayer: () => void = () => {};
  @Event onSearch: () => void = () => {};
  @Local feed: HomeData | null = null;
  @Local loading: boolean = true;
  @Local refreshing: boolean = false;
  @Local error: string = '';
  @Local wide: boolean = false;
  private source: PlaylistDataSource = new PlaylistDataSource();
  aboutToAppear(): void { this.load(); }
  private async load(): Promise<void> {
    try { const feed = await HomeService.load(); this.feed = feed; this.source.reset(feed.playlists); this.error = ''; }
    catch (error) { this.error = (error as Error).message; }
    finally { this.loading = false; this.refreshing = false; }
  }
  @Builder
  private heading(title: string, subtitle: string) {
    Row() { Text(title).fontSize(21).fontWeight(FontWeight.Bold).fontColor('#EFF4F0'); Blank(); Text(subtitle).fontSize(11).fontColor('#8CA296') }.width('100%').padding({ top: 22, bottom: 14 })
  }
  build() {
    Column() {
      Row() {
        Column({ space: 4 }) { Text('发现').fontSize(30).fontWeight(FontWeight.Bold).fontColor('#F1F6F2'); Text('总有一首，刚好懂你').fontSize(12).fontColor('#839E8E') }.alignItems(HorizontalAlign.Start)
        Blank()
        Button('⌕').width(44).height(44).backgroundColor('#21392D').fontColor('#C4DECF').fontSize(28).accessibilityText('搜索音乐').onClick(() => this.onSearch())
      }.padding({ left: 22, right: 22, top: 14, bottom: 18 }).width('100%')
      if (this.loading) {
        Column({ space: 20 }) { LoadingProgress().width(38).height(38).color('#B3E6C9'); Text('正在寻找好音乐…').fontColor('#9AB2A3').fontSize(13) }.layoutWeight(1).justifyContent(FlexAlign.Center)
      } else {
        Refresh({ refreshing: $$this.refreshing }) {
          List({ space: 0 }) {
            if (this.error) { ListItem() { Column({ space: 10 }) { Text(this.error).fontColor('#E8B49F').fontSize(12); Button('重新加载').onClick(() => this.load()).backgroundColor('#284734').fontColor('#CEE8D7') }.width('100%').padding(18) } }
            if (this.feed) {
              ListItem() {
                Swiper() {
                  ForEach(this.feed.banners, (banner: Banner) => {
                    Stack({ alignContent: Alignment.Start }) {
                      Image(banner.coverUrl.startsWith('https://') ? banner.coverUrl : $rawfile(banner.coverUrl)).width('100%').height('100%').objectFit(ImageFit.Cover)
                      Column().width('100%').height('100%').linearGradient({ angle: 90, colors: [['#F0E2ECD9', 0], ['#BFE2ECD9', 0.42], ['#20E2ECD9', 1]] })
                      Column({ space: 12 }) {
                        Text(banner.subtitle).fontSize(9).fontColor('#33574D').letterSpacing(1)
                        Text(banner.title).fontSize(this.wide ? 36 : 27).fontWeight(FontWeight.Bold).lineHeight(this.wide ? 48 : 38).fontColor('#163C30')
                        Text('精选歌单  ↗').fontSize(11).fontColor('#365D4D').margin({ top: 7 })
                      }.alignItems(HorizontalAlign.Start).padding(22)
                    }.width('100%').height(this.wide ? 240 : 202).borderRadius(20).clip(true).onClick(() => this.onPlaylist(banner.targetId))
                  }, (banner: Banner) => banner.id.toString())
                }.autoPlay(true).interval(6000).indicator(new DotIndicator().color('#609482').selectedColor('#D1F0DD').itemWidth(4).itemHeight(4).selectedItemWidth(12).selectedItemHeight(4)).height(this.wide ? 240 : 202)
              }
              ListItem() {
                Column() {
                  this.heading('每日推荐', 'YOUR DAILY MIX')
                  Scroll() {
                    Row({ space: 12 }) {
                      ForEach(this.feed.daily.slice(0, 12), (song: Song, index: number) => {
                        Column({ space: 9 }) {
                          CoverArt({ source: song.coverUrl, edge: this.wide ? 164 : 130, radius: 15 })
                          Text(song.title).fontColor('#DFEDE2').fontSize(12).maxLines(1).width(this.wide ? 164 : 130)
                          Text(song.artist).fontSize(10).fontColor('#7F9B89')
                        }.alignItems(HorizontalAlign.Start).onClick(() => { if (this.feed) { PlayerService.playQueue(this.feed.daily, index); this.onPlayer(); } })
                      }, (song: Song) => song.id.toString())
                    }
                  }.scrollable(ScrollDirection.Horizontal).scrollBar(BarState.Off).width('100%')
                  this.heading('推荐歌单', 'CURATED PLAYLISTS')
                }
              }
              if (this.feed.daily.length === 0 && this.feed.playlists.length === 0) {
                ListItem() { Text('还没有推荐内容，下拉刷新再看看').fontSize(13).fontColor('#8CA794').padding(24).width('100%').textAlign(TextAlign.Center) }
              }
              LazyForEach(this.source, (playlist: Playlist) => {
                ListItem() {
                  Row({ space: 14 }) {
                    CoverArt({ source: playlist.coverUrl, edge: 64, radius: 12 })
                    Column({ space: 8 }) {
                      Text(playlist.name).fontSize(15).fontColor('#E6F1E8').fontWeight(FontWeight.Medium).maxLines(1)
                      Text(playlist.description).fontSize(11).fontColor('#809C88').maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
                      Text(playlist.playCount > 0 ? (playlist.playCount / 10000).toFixed(1) + ' 万次聆听' : playlist.songs.length + ' 首 · 本地歌单').fontSize(10).fontColor('#9EBDA7')
                    }.layoutWeight(1).alignItems(HorizontalAlign.Start)
                    Text('›').fontSize(24).fontColor('#9AB8A1')
                  }.width('100%').padding({ top: 10, bottom: 10 }).onClick(() => this.onPlaylist(playlist.id)).stateStyles({ pressed: { opacity: 0.65 } })
                }
              }, (playlist: Playlist) => playlist.id.toString())
              ListItem() { Text(session.demo ? '本地曲库 · 戴上耳机，听见喜欢的声音' : '已经听见全部灵感').fontSize(10).fontColor('#657F6D').width('100%').textAlign(TextAlign.Center).padding(24) }
            }
          }.cachedCount(4).scrollBar(BarState.Off).padding({ left: 22, right: 22 }).width('100%').height('100%')
        }.onRefreshing(() => this.load()).layoutWeight(1)
      }
    }.width('100%').height('100%').onAreaChange((_, area: Area) => this.wide = Number(area.width) >= 600)
  }
}
