export type Role = 'listener' | 'operator';
export interface User { id: number; nickname: string; avatarUrl: string; role: Role; vipLevel: number; }
export interface LoginResp { token: string; user: User; }
export interface Song { id: number; title: string; artist: string; coverUrl: string; playUrl: string; duration: number; lrc: string; color: string; }
export interface Playlist { id: number; name: string; description: string; coverUrl: string; playCount: number; songs: Song[]; }
export interface Banner { id: number; title: string; subtitle: string; targetId: number; coverUrl: string; }
export interface HomeData { banners: Banner[]; daily: Song[]; playlists: Playlist[]; }
export interface PageResult { list: Song[]; hasMore: boolean; }
export interface MusicComment { id: number; songId: number; nickname: string; content: string; createdAt: number; }
export interface LyricLine { timeMs: number; text: string; }
export interface SocketMessage { type: string; data?: MusicComment; positionMs?: number; songId?: number; }
