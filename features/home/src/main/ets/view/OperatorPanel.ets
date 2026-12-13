import { Song, SongCell, MusicDataSource, PlayerService, session } from '@cloud/commons';
import { HomeService } from '../service/HomeService';
@ComponentV2
export struct OperatorPanel {
  @Event onPlayer: () => void = () => {};
  @Local songs: Song[] = [];
  @Local playlists: number = 0;
  @Local error: string = '';
  @Local loading: boolean = false;
  private source: MusicDataSource = new MusicDataSource();
  aboutToAppear(): void { this.load(); }
  private async load(): Promise<void> {
    this.loading = true;
    try { const data = await HomeService.load(); this.songs = data.daily; this.playlists = data.playlists.length; this.source.reset(this.songs); this.error = ''; }
    catch (error) { this.error = (error as Error).message; }
    finally { this.loading = false; }
  }
  build() {
    Column({ space: 18 }) {
      Text('内容工作台').fontSize(28).fontWeight(FontWeight.Bold).fontColor('#F0F5EF').width('100%')
      Text('你好，' + (session.user?.nickname || '内容运营')).fontSize(12).fontColor('#8DAB96').width('100%')
      Row({ space: 12 }) {
        Column({ space: 10 }) { Text(this.songs.length.toString()).fontSize(32).fontColor('#C7EBD3'); Text('可用曲目').fontSize(11).fontColor('#8FAB99') }.layoutWeight(1).padding(24).backgroundColor('#213B2A').borderRadius(18)
        Column({ space: 10 }) { Text(this.playlists.toString()).fontSize(32).fontColor('#C7EBD3'); Text('推荐歌单').fontSize(11).fontColor('#8FAB99') }.layoutWeight(1).padding(24).backgroundColor('#213B2A').borderRadius(18)
      }
      Row() { Text('曲库试听与验收').fontColor('#D3E7D9').fontSize(16); Blank(); Button(this.loading ? '加载中' : '刷新').fontColor('#A7CDB5').backgroundColor('#274631').fontSize(11).enabled(!this.loading).onClick(() => this.load()) }.width('100%')
      if (this.error) { Text(this.error).fontColor('#EDAC98').fontSize(12) }
      Text('运营角色可核查曲库和试听。评论互动入口仅面向听众。').fontSize(11).lineHeight(19).fontColor('#8DA996').width('100%')
      List() {
        LazyForEach(this.source, (song: Song, index: number) => { ListItem() { SongCell({ song: song, onSelect: () => { PlayerService.playQueue(this.songs, index); this.onPlayer(); } }) } }, (song: Song) => song.id.toString())
      }.cachedCount(4).layoutWeight(1).width('100%')
    }.padding(22).width('100%').height('100%')
  }
}
