import { CloudMusicApp, closePlayer } from '@cloud/shell';
@Entry
@ComponentV2
struct Index {
  onBackPress(): boolean { return closePlayer(); }
  build() { Stack() { CloudMusicApp() }.width('100%').height('100%') }
}
