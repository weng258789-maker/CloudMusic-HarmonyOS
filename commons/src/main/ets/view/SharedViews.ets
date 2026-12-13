import { Song } from '../model/Models';
import { playerStore } from '../store/Stores';
import { PlayerService } from '../service/PlayerService';
import { ControlIcon } from './ControlIcon';

@ComponentV2
export struct CoverArt {
  @Param source: string = '';
  @Param edge: number = 52;
  @Param radius: number = 12;
  build() {
    Image(this.source.startsWith('https://') ? this.source : $rawfile(this.source || 'covers/landscape0.jpg'))
      .width(this.edge).height(this.edge).borderRadius(this.radius).objectFit(ImageFit.Cover)
      .backgroundColor('#234643').alt('音乐封面')
  }
}

@ComponentV2
export struct SongCell {
  @Require @Param song: Song;
  @Param number: number = 0;
  @Event onSelect: () => void = () => {};
  build() {
    Row({ space: 12 }) {
      if (this.number > 0) { Text(this.number.toString().padStart(2, '0')).fontSize(12).fontColor('#81918C').width(24) }
      CoverArt({ source: this.song.coverUrl, edge: 48, radius: 9 })
      Column({ space: 6 }) {
        Text(this.song.title).fontSize(15).fontWeight(FontWeight.Medium).fontColor(playerStore.current?.id === this.song.id ? '#A8E5C8' : '#EFF6F1').maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
        Text(this.song.artist).fontSize(11).fontColor('#8B9B95').maxLines(1).width('100%')
      }.layoutWeight(1).alignItems(HorizontalAlign.Start)
      ControlIcon({ iconName: playerStore.current?.id === this.song.id && playerStore.isPlaying ? 'equalizer' : 'play', edge: 24 })
    }.width('100%').padding({ top: 9, bottom: 9 }).onClick(() => this.onSelect())
      .stateStyles({ pressed: { opacity: 0.65 } })
  }
}

@ComponentV2
export struct MiniPlayer {
  @Event onExpand: () => void = () => {};
  build() {
    if (playerStore.current) {
      Column() {
        Row({ space: 12 }) {
          CoverArt({ source: playerStore.current.coverUrl, edge: 42, radius: 21 }).onClick(() => this.onExpand())
          Column({ space: 4 }) {
            Text(playerStore.current.title).fontColor('#F1F7F3').fontSize(13).maxLines(1)
            Text(playerStore.error ? '播放失败，点击重试' : playerStore.current.artist).fontColor('#8FA69B').fontSize(10).maxLines(1)
          }.alignItems(HorizontalAlign.Start).layoutWeight(1).onClick(() => this.onExpand())
          Button({ type: ButtonType.Circle }) { ControlIcon({ iconName: playerStore.isPlaying ? 'pause' : 'play', edge: 22 }) }.padding(0).backgroundColor('#2D4D39').width(40).height(40)
            .accessibilityText('播放或暂停').onClick(() => PlayerService.toggle())
          Button({ type: ButtonType.Circle }) { ControlIcon({ iconName: 'next', edge: 22 }) }.padding(0).backgroundColor(Color.Transparent).width(40).height(40)
            .accessibilityText('下一首').onClick(() => PlayerService.next())
        }.padding({ left: 14, right: 10, top: 10, bottom: 9 }).width('100%')
        Progress({ value: playerStore.percent, total: 100, type: ProgressType.Linear }).color('#A8E5C8').backgroundColor('#31443C').style({ strokeWidth: 2 }).width('100%')
      }.backgroundColor('#1B3028').borderRadius(14).clip(true).margin({ left: 16, right: 16, bottom: 8 })
    }
  }
}
