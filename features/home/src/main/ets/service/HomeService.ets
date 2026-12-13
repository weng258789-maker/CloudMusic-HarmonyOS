import { HomeData, Playlist, PageResult, DemoData, HttpService, session } from '@cloud/commons';
export class HomeService {
  static async load(): Promise<HomeData> { return session.demo ? DemoData.home() : HttpService.get<HomeData>('/home/feed'); }
  static async playlist(id: number): Promise<Playlist> {
    if (session.demo) { const playlist = DemoData.playlists().find((item: Playlist) => item.id === id); if (!playlist) { throw new Error('歌单不存在'); } return playlist; }
    return HttpService.get<Playlist>('/playlist/' + id);
  }
  static async search(keyword: string, page: number, size: number = 20): Promise<PageResult> {
    if (session.demo) {
      const matched = DemoData.songs().filter((song) => (song.title + song.artist).includes(keyword));
      const limit = Math.min(size, 5);
      return { list: matched.slice((page - 1) * limit, page * limit), hasMore: page * limit < matched.length };
    }
    return HttpService.get<PageResult>('/search?keyword=' + encodeURIComponent(keyword) + '&page=' + page + '&pageSize=' + size);
  }
}
