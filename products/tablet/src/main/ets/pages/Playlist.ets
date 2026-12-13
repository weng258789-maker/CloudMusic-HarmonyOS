import { PlaylistScreen, closePlayer } from '@cloud/shell';
@Entry
@ComponentV2
struct Playlist {
  onBackPress(): boolean { return closePlayer(); }
  build() { Stack() { PlaylistScreen() }.width('100%').height('100%') }
}
