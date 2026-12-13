import { Song, Playlist, HomeData, MusicComment } from '../model/Models';
const TITLES: string[] = ['日落之后', '海岸来信', '漫游星球', '雨中的城', '森林呼吸', '凌晨两点', '橘色夏天', '月光航线', '风的形状', '下一站晴天'];
const COLORS: string[] = ['#F1AD7D', '#75C7CA', '#A9A0E7', '#7D9CCB', '#92B8A0', '#AFA2C5', '#EAB66E', '#83ABCB', '#C4BE93', '#9DBCC4'];
export class DemoData {
  static songs(): Song[] { return DemoData.originals(); }
  static originals(): Song[] {
    return TITLES.map((title: string, index: number): Song => {
      return { id: index + 1, title: title, artist: '云间声音实验室', coverUrl: 'covers/landscape' + index + '.jpg',
        playUrl: 'demo' + index + '.wav', duration: 48000, color: COLORS[index],
        lrc: '[00:00.00]「' + title + '」\n[00:04.00]把今天的声音，留给自己\n[00:08.00]沿着旋律，慢慢出发\n[00:12.00]风从很远的地方吹来\n[00:16.00]世界在耳边轻轻展开\n[00:20.00]让时间，在这一刻停下来\n[00:24.00]还有一束光，等你发现\n[00:28.00]越过城市，越过人海\n[00:32.00]听见心里安静的答案\n[00:36.00]和喜欢的旋律，再待一会\n[00:40.00]每一次出发，都值得期待\n[00:44.00]原创器乐示例 · 字幕为演示文案' };
    });
  }
  static playlists(): Playlist[] {
    const names: string[] = ['给耳朵放个假', '沿着海岸，慢慢走', '深夜的独处时刻', '把日常调成暖色', '在森林里深呼吸', '不赶时间的周末'];
    const songs = DemoData.originals();
    const coverIndexes: number[] = [0, 1, 2, 6, 4, 8];
    const originalPlaylists: Playlist[] = names.map((name: string, index: number): Playlist => {
      return { id: index + 1, name: name, description: '把生活的音量调低一点，让旋律陪你走过每一个平凡的瞬间。原创器乐精选，适合专注、漫步与放空。',
        coverUrl: songs[coverIndexes[index]].coverUrl, playCount: (index + 2) * 12840, songs: songs.slice(index).concat(songs.slice(0, index)) };
    });
    return originalPlaylists;
  }
  static home(): HomeData {
    return { banners: [{ id: 1, title: '给耳朵放个假', subtitle: '原创器乐 / INSTRUMENTAL', targetId: 1, coverUrl: 'covers/landscape0.jpg' },
      { id: 2, title: '沿着海岸，慢慢走', subtitle: '海岸来信 / COASTLINE', targetId: 2, coverUrl: 'covers/landscape1.jpg' }], daily: DemoData.songs(), playlists: DemoData.playlists() };
  }
  static comments(songId: number): MusicComment[] {
    return [{ id: songId * 10, songId: songId, nickname: '云间编辑', content: '欢迎来到云间。戴上耳机，留一点时间给自己。', createdAt: Date.now() }];
  }
}
