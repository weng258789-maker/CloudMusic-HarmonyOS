import { router } from '@kit.ArkUI';
import { LoginPanel } from '@cloud/login';
import { HomePanel, SearchPanel, PlaylistPanel, OperatorPanel } from '@cloud/home';
import { PlayerPanel } from '@cloud/player';
import { session, SessionStore, PlayerStore, playerStore, PlayerService, AppContext, MiniPlayer, Song, MusicDataSource, SongCell, DemoData, ControlIcon } from '@cloud/commons';

@ObservedV2
export class OverlayState { @Trace playerOpen: boolean = false; }
export const overlay: OverlayState = new OverlayState();
export function closePlayer(): boolean { if (overlay.playerOpen) { overlay.playerOpen = false; return true; } return false; }

@ComponentV2
export struct PlayerOverlay {
  @Param wide: boolean = false;
  @Local shortWindow: boolean = false;
  build() {
    if (overlay.playerOpen && playerStore.current) {
      Stack() {
        if (this.wide) { Column().width('100%').height('100%').backgroundColor('#AA07120B').onClick(() => this.hide()) }
        PlayerPanel({ onClose: () => this.hide() }).width(this.wide ? this.shortWindow ? '94%' : 480 : '100%').height(this.wide ? '94%' : '100%')
          .borderRadius(this.wide ? 28 : 0).clip(true)
      }.width('100%').height('100%').onAreaChange((_, area: Area) => this.shortWindow = Number(area.height) * 0.94 < 760)
        .transition(TransitionEffect.asymmetric(TransitionEffect.translate({ y: '100%' }).animation({ duration: 350, curve: Curve.FastOutSlowIn }), TransitionEffect.opacity(0).combine(TransitionEffect.translate({ y: '100%' })).animation({ duration: 280, curve: Curve.EaseIn })))
    }
  }
  private hide(): void { this.getUIContext().animateTo({ duration: 280 }, () => overlay.playerOpen = false); }
}

@ComponentV2
export struct ProfilePanel {
  @Event onPlayer: () => void = () => {};
  @Local favorites: Song[] = [];
  @Local error: string = '';
  private source: MusicDataSource = new MusicDataSource();
  aboutToAppear(): void { this.loadFavorites(); }
  @Monitor('store.favorites')
  private loadFavorites(): void {
    if (session.demo) { this.favorites = DemoData.songs().filter((song: Song) => playerStore.favorites.includes(song.id)); }
    else { this.favorites = playerStore.queue.filter((song: Song) => playerStore.favorites.includes(song.id)); }
    this.source.reset(this.favorites);
  }
  @Local store: PlayerStore = playerStore;
  private async logout(): Promise<void> {
    try { await PlayerService.release(); await AppContext.clear(); }
    catch (_) { this.error = '退出时遇到问题，请重试'; }
  }
  build() {
    Column({ space: 18 }) {
      Text('我的音乐空间').fontSize(28).fontWeight(FontWeight.Bold).fontColor('#F0F6EF').width('100%')
      Row({ space: 16 }) {
        Text('♫').fontSize(36).fontColor('#BDDCC7').width(70).height(70).textAlign(TextAlign.Center).backgroundColor('#2A4834').borderRadius(35)
        Column({ space: 8 }) { Text(session.user?.nickname || '').fontSize(21).fontColor('#DFEEE1'); Text(session.user?.role === 'operator' ? '内容运营' : '听众 · 用音乐记录生活').fontSize(12).fontColor('#94AF9A') }.alignItems(HorizontalAlign.Start)
      }.width('100%').padding(20).backgroundColor('#1E3527').borderRadius(22)
      Row() { Text('我喜欢的音乐').fontColor('#CCE2D0').fontSize(17); Blank(); Text(playerStore.favorites.length + ' 首').fontSize(11).fontColor('#8BA994') }.width('100%')
      if (this.favorites.length === 0) { Text('在播放页点亮爱心，收藏你的心动旋律').fontColor('#7F9E88').fontSize(12).width('100%') }
      List() {
        LazyForEach(this.source, (song: Song, index: number) => { ListItem() { SongCell({ song: song, onSelect: () => { PlayerService.playQueue(this.favorites, index); this.onPlayer(); } }) } }, (song: Song) => song.id.toString())
      }.cachedCount(4).layoutWeight(1).width('100%')
      if (this.error) { Text(this.error).fontColor('#ECB09C').fontSize(12) }
      Text(session.demo ? '本地曲库 · 离线播放 / 本机评论' : '已连接教师服务').fontSize(11).fontColor('#7E9D87')
      Button('退出登录').width('100%').backgroundColor('#284130').fontColor('#BFD6C4').onClick(() => this.logout())
    }.padding(22).width('100%').height('100%')
  }
}

@ComponentV2
export struct CloudMusicApp {
  @Local tab: number = 0;
  @Local wide: boolean = false;
  @Local auth: SessionStore = session;
  @Monitor('auth.user')
  private sessionChanged(): void { this.tab = 0; overlay.playerOpen = false; if (!this.auth.user) { PlayerService.release().catch(() => {}); } }
  private showPlayer(): void { this.getUIContext().animateTo({ duration: 350, curve: Curve.FastOutSlowIn }, () => overlay.playerOpen = true); }
  private playlist(id: number): void { router.pushUrl({ url: 'pages/Playlist', params: { playlistId: id.toString() } }); }
  @Builder
  private navigation(vertical: boolean) {
    Flex({ direction: vertical ? FlexDirection.Column : FlexDirection.Row, justifyContent: FlexAlign.SpaceAround, alignItems: ItemAlign.Center }) {
      ForEach(session.user?.role === 'operator' ? ['工作台', '搜索', '我的'] : ['发现', '搜索', '我的'], (name: string, index: number) => {
        Column({ space: 6 }) {
          Text(['◈', '⌕', '♫'][index]).fontSize(23).fontColor(this.tab === index ? '#BFE7C9' : '#6C8976')
          Text(name).fontSize(10).fontColor(this.tab === index ? '#C5E6CE' : '#799782')
        }.padding(12).borderRadius(14).backgroundColor(this.tab === index && vertical ? '#233F2C' : Color.Transparent).onClick(() => this.tab = index)
      })
    }.width(vertical ? 86 : '100%').height(vertical ? '100%' : 64).backgroundColor('#10261A')
  }
  @Builder
  private body() {
    if (this.tab === 0) {
      if (session.user?.role === 'operator') { OperatorPanel({ onPlayer: () => this.showPlayer() }) }
      else { HomePanel({ onPlayer: () => this.showPlayer(), onPlaylist: (id: number) => this.playlist(id), onSearch: () => this.tab = 1 }) }
    } else if (this.tab === 1) { SearchPanel({ onPlayer: () => this.showPlayer(), onPlaylist: (id: number) => this.playlist(id) }) }
    else { ProfilePanel({ onPlayer: () => this.showPlayer() }) }
  }
  build() {
    Stack() {
      if (!session.ready) { LoadingProgress().width(40).height(40).color('#B4D9BE') }
      else if (!session.user) { LoginPanel() }
      else {
        Row() {
          if (this.wide) { this.navigation(true) }
          Column() {
            Column() { this.body() }.layoutWeight(1).width('100%')
            MiniPlayer({ onExpand: () => this.showPlayer() })
            if (!this.wide) { this.navigation(false) }
          }.layoutWeight(1).height('100%')
        }.width('100%').height('100%')
        PlayerOverlay({ wide: this.wide })
      }
    }.width('100%').height('100%').backgroundColor('#11291C').onAreaChange((_, area: Area) => this.wide = Number(area.width) >= 840)
  }
}

interface PlaylistParams { playlistId?: string; }
@ComponentV2
export struct PlaylistScreen {
  @Local playlistId: number = 0;
  @Local wide: boolean = false;
  aboutToAppear(): void {
    const params = router.getParams() as PlaylistParams;
    const id = Number(params?.playlistId || '0');
    if (Number.isInteger(id) && id > 0) { this.playlistId = id; }
  }
  build() {
    Stack() {
      Column() {
        Row() { Button({ type: ButtonType.Circle }) { ControlIcon({ iconName: 'chevron_left', edge: 26 }) }.padding(0).width(44).height(44).backgroundColor('#2B4A35').border({ width: 1, color: '#54775D' }).accessibilityText('返回上一页').onClick(() => router.back()); Text('歌单').margin({ left: 10 }).fontColor('#D5E8D9').fontSize(15); Blank(); Text('CURATED FOR YOU').fontSize(9).fontColor('#7D9C85').letterSpacing(2) }.padding({ left: 12, right: 24, top: 8, bottom: 12 }).width('100%')
        if (this.playlistId > 0 && session.user) { PlaylistPanel({ playlistId: this.playlistId, onPlayer: () => this.getUIContext().animateTo({ duration: 350 }, () => overlay.playerOpen = true) }).layoutWeight(1) }
        else { Text('歌单参数无效或登录已过期').fontColor('#CABFA7').layoutWeight(1); Button('返回首页').onClick(() => router.replaceUrl({ url: 'pages/Index' })) }
        MiniPlayer({ onExpand: () => this.getUIContext().animateTo({ duration: 350 }, () => overlay.playerOpen = true) })
      }.width('100%').height('100%')
      PlayerOverlay({ wide: this.wide })
    }.width('100%').height('100%').backgroundColor('#11291C').onAreaChange((_, area: Area) => this.wide = Number(area.width) >= 840)
  }
}
