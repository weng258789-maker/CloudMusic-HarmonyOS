import { PlayerStore, playerStore, session, Song, MusicComment, PlayerService, formatTime, MusicDataSource, SongCell, ControlIcon } from '@cloud/commons';
import { DiscCanvas } from './DiscCanvas';
import { LyricView } from './LyricView';
import { CommentSocket } from '../service/CommentSocket';
import { CommentService } from '../service/CommentService';
import { SpectrumDecoration } from './SpectrumDecoration';
@ComponentV2
export struct PlayerPanel {
  @Param store: PlayerStore = playerStore;
  @Event onClose: () => void = () => {};
  @Local tab: number = 0;
  @Local compact: boolean = false;
  @Local comments: MusicComment[] = [];
  @Local comment: string = '';
  @Local message: string = '';
  @Local socketStatus: string = '';
  @Local sending: boolean = false;
  @Local queueVisible: boolean = false;
  @Local follow: boolean = false;
  @Local dragging: boolean = false;
  @Local dragPosition: number = 0;
  private socket: CommentSocket = new CommentSocket();
  private revision: number = 0;
  private queueSource: MusicDataSource = new MusicDataSource();
  aboutToAppear(): void { this.subscribe(); this.queueSource.reset(this.store.queue); }
  @Monitor('store.current')
  private changed(): void { this.subscribe(); this.queueSource.reset(this.store.queue); }
  private async subscribe(): Promise<void> {
    const revision = ++this.revision; this.socket.close(); this.comments = []; this.message = ''; this.comment = ''; this.sending = false;
    const song = this.store.current;
    if (!song) { return; }
    if (session.user?.role !== 'listener') { return; }
    if (session.demo) { this.socketStatus = '离线演示 · 评论仅保存在本机'; }
    else {
      this.socket.onComment = (comment: MusicComment) => { if (revision === this.revision) { this.mergeComment(comment); } };
      this.socket.onStatus = (status: string) => { if (revision === this.revision) { this.socketStatus = status; } };
      this.socket.onPosition = (position: number) => { if (revision === this.revision && this.follow && Math.abs(position - this.store.positionMs) > 1200) { PlayerService.seek(position); } };
      this.socket.connect(song.id);
    }
    try {
      const comments = await CommentService.list(song.id);
      if (revision === this.revision) { comments.forEach((comment: MusicComment) => this.mergeComment(comment)); }
    } catch (error) { if (revision === this.revision) { this.message = (error as Error).message; } }
  }
  private mergeComment(comment: MusicComment): void {
    if (comment.songId !== this.store.current?.id || this.comments.some((item: MusicComment) => item.id === comment.id)) { return; }
    this.comments = [comment].concat(this.comments).sort((a: MusicComment, b: MusicComment) => b.createdAt - a.createdAt).slice(0, 100);
  }
  private async send(): Promise<void> {
    const song = this.store.current; if (!song || this.sending) { return; }
    this.sending = true; this.message = ''; const revision = this.revision;
    try {
      const comment = await CommentService.send(song.id, this.comment);
      if (revision === this.revision) { this.mergeComment(comment); this.comment = ''; }
    } catch (error) { if (revision === this.revision) { this.message = (error as Error).message; } }
    finally { if (revision === this.revision) { this.sending = false; } }
  }
  aboutToDisappear(): void { ++this.revision; this.socket.close(); }
  @Builder
  private commentsView() {
    Column({ space: 12 }) {
      Text(this.socketStatus).fontSize(10).fontColor('#8FAC99').width('100%')
      if (!session.demo) { Button(this.follow ? '已开启：跟随设备歌词进度' : '跟随设备歌词进度').backgroundColor('#294536').fontColor('#CAE6D3').fontSize(11).onClick(() => this.follow = !this.follow) }
      List({ space: 12 }) {
        ForEach(this.comments, (comment: MusicComment) => {
          ListItem() { Column({ space: 8 }) {
            Row() { Text(comment.nickname).fontColor('#BEDFC9').fontSize(12); Blank(); Text(new Date(comment.createdAt).toLocaleTimeString()).fontColor('#74907D').fontSize(10) }.width('100%')
            Text(comment.content).fontColor('#CDDED0').fontSize(13).lineHeight(22).width('100%')
          }.padding(15).backgroundColor('#1E3628').borderRadius(14).width('100%') }
        }, (comment: MusicComment) => comment.id.toString())
      }.layoutWeight(1).width('100%').scrollBar(BarState.Off)
      if (this.message) { Text(this.message).fontSize(11).fontColor('#EBB298') }
      Row({ space: 8 }) {
        TextInput({ text: this.comment, placeholder: '分享此刻的心情…' }).layoutWeight(1).fontColor('#E3F2E7').backgroundColor('#263F31').maxLength(200).onChange((value: string) => this.comment = value)
        Button(this.sending ? '…' : '发送').backgroundColor('#BCE5CC').fontColor('#21442E').enabled(!this.sending && this.comment.trim().length > 0).onClick(() => this.send())
      }.width('100%')
    }.width('100%').height('100%').padding({ left: 8, right: 8 })
  }
  @Builder
  private transport() {
    Column({ space: 10 }) {
      if (this.store.error) { Text(this.store.error + ' · 点击播放重试').fontSize(11).fontColor('#F2B59F').maxLines(2) }
      Row() {
        Column({ space: 6 }) { Text(this.store.current?.title || '').fontColor('#EFF5EA').fontSize(23).fontWeight(FontWeight.Bold).maxLines(1); Text(this.store.current?.artist || '').fontSize(11).fontColor('#9CB7A2') }.alignItems(HorizontalAlign.Start).layoutWeight(1)
        Button({ type: ButtonType.Circle }) { ControlIcon({ iconName: this.store.favorites.includes(this.store.current?.id || 0) ? 'heart_filled' : 'heart', edge: 26 }) }.padding(0).backgroundColor(Color.Transparent).width(44).height(44).accessibilityText('收藏歌曲').onClick(() => { if (this.store.current) { PlayerService.favorite(this.store.current.id); } })
      }.width('100%')
      Slider({ value: this.dragging ? this.dragPosition : this.store.positionMs, min: 0, max: Math.max(1, this.store.durationMs), style: SliderStyle.OutSet })
        .selectedColor('#BDDFC1').trackColor('#3D5742').blockColor('#E4F3DD').blockSize({ width: 10, height: 10 }).trackThickness(3)
        .onChange((value: number, mode: SliderChangeMode) => {
          if (mode === SliderChangeMode.Begin || mode === SliderChangeMode.Moving) { this.dragging = true; this.dragPosition = value; }
          else { this.dragging = false; PlayerService.seek(value); }
        })
      Row() { Text(formatTime(this.dragging ? this.dragPosition : this.store.positionMs)).fontColor('#91AB97').fontSize(10); Blank(); Text(formatTime(this.store.durationMs)).fontColor('#91AB97').fontSize(10) }.width('100%')
      Row() {
        Button({ type: ButtonType.Normal }) {
          Column({ space: 4 }) {
            ControlIcon({ iconName: ['repeat', 'repeat_one', 'shuffle'][this.store.mode], edge: 26 })
            Text(['列表循环', '单曲循环', '随机播放'][this.store.mode]).fontSize(10).fontWeight(FontWeight.Medium).fontColor('#E4F2DE').maxLines(1)
          }
        }.width(68).height(58).padding(4).borderRadius(14).backgroundColor('#294D36').border({ width: 1, color: '#52765A' }).onClick(() => PlayerService.cycleMode()).accessibilityText('切换播放模式，当前为' + ['列表循环', '单曲循环', '随机播放'][this.store.mode])
        Blank()
        Button({ type: ButtonType.Circle }) { ControlIcon({ iconName: 'previous', edge: 25 }) }.padding(0).backgroundColor('#254732').width(44).height(44).onClick(() => PlayerService.previous()).accessibilityText('上一首')
        Blank()
        Button({ type: ButtonType.Circle }) {
          if (this.store.status === 'loading' || this.store.status === 'initialized') { LoadingProgress().width(28).height(28).color('#173F29') }
          else { ControlIcon({ iconName: this.store.isPlaying ? 'pause' : 'play', edge: 30, dark: true }) }
        }.padding(0).width(66).height(66).backgroundColor('#C2E7C5').onClick(() => PlayerService.toggle()).accessibilityText('播放或暂停')
        Blank()
        Button({ type: ButtonType.Circle }) { ControlIcon({ iconName: 'next', edge: 25 }) }.padding(0).backgroundColor('#254732').width(44).height(44).onClick(() => PlayerService.next()).accessibilityText('下一首')
        Blank()
        Button({ type: ButtonType.Circle }) { ControlIcon({ iconName: 'queue', edge: 25 }) }.padding(0).backgroundColor(this.queueVisible ? '#3C6344' : '#254732').width(44).height(44).onClick(() => this.queueVisible = !this.queueVisible).accessibilityText('播放队列')
      }.width('100%').margin({ bottom: 10 })
    }.width('100%')
  }
  @Builder
  private stage() {
      Stack() {
        if (this.queueVisible) {
          List() {
            LazyForEach(this.queueSource, (song: Song, index: number) => { ListItem() { SongCell({ song: song, number: index + 1, onSelect: () => { PlayerService.playQueue(this.store.queue, index); this.queueVisible = false; } }) } }, (song: Song) => song.id.toString())
          }.cachedCount(4).width('100%').height('100%')
        } else if (this.tab === 0) {
          Column({ space: 24 }) {
            Stack({ alignContent: Alignment.Center }) {
              DiscCanvas({ coverUrl: this.store.current?.coverUrl || '', playing: this.store.isPlaying, edge: this.compact ? 174 : 280 })
              Progress({ value: this.store.percent, total: 100, type: ProgressType.Ring }).width(this.compact ? 184 : 296).height(this.compact ? 184 : 296).color('#9BCBA5').backgroundColor('#2C4934').style({ strokeWidth: 2 })
            }.width(this.compact ? 184 : 296).height(this.compact ? 184 : 296)
            if (!this.compact) { SpectrumDecoration({ playing: this.store.isPlaying }) }
            Text('给忙碌的生活，留一段旋律').fontSize(11).fontColor('#75967D').letterSpacing(2)
          }.width('100%').height('100%').justifyContent(FlexAlign.Center)
        } else if (this.tab === 1) { LyricView({ store: this.store }) }
        else if (session.user?.role === 'listener') { this.commentsView() }
      }.width('100%').height('100%').clip(true)
  }
  build() {
    Column({ space: 16 }) {
      Row() {
        Button({ type: ButtonType.Circle }) { ControlIcon({ iconName: 'chevron_down', edge: 28 }) }.padding(0).width(44).height(44).backgroundColor('#365B41').border({ width: 1, color: '#6C8D71' }).accessibilityText('收起播放页').onClick(() => this.onClose())
        Blank(); Text(this.queueVisible ? '播放队列 · ' + this.store.queue.length : '正在播放').fontSize(12).fontColor('#9FBEA6').letterSpacing(2); Blank()
        Text('♫').fontColor('#AFCEB6').width(42).textAlign(TextAlign.Center)
      }.width('100%')
      if (!this.queueVisible) {
        Row({ space: 24 }) {
          ForEach(session.user?.role === 'listener' ? ['唱片', '歌词', '评论'] : ['唱片', '歌词'], (label: string, index: number) => {
            Text(label).fontSize(12).fontColor(this.tab === index ? '#D1EDCF' : '#77977F').fontWeight(this.tab === index ? FontWeight.Bold : FontWeight.Normal).onClick(() => this.tab = index)
          })
        }.justifyContent(FlexAlign.Center).width('100%')
      }
      if (this.compact) {
        Row({ space: 24 }) {
          Column() { this.stage() }.layoutWeight(1).height('100%')
          Column() { this.transport() }.layoutWeight(1).height('100%').justifyContent(FlexAlign.Center)
        }.layoutWeight(1).width('100%')
      } else {
        Column() { this.stage() }.layoutWeight(1).width('100%')
        this.transport()
      }
    }.padding({ left: 24, right: 24, top: 12, bottom: 12 }).width('100%').height('100%')
      .onAreaChange((_, area: Area) => this.compact = Number(area.width) >= 600 && Number(area.height) < 760)
      .linearGradient({ angle: 155, colors: [['#284C37', 0], ['#102B1C', 0.8]] })
  }
}
