import { MusicComment, DemoData, HttpService, session } from '@cloud/commons';
import { preferences } from '@kit.ArkData';
import { AppContext } from '@cloud/commons';
interface CommentBody { content: string; }
export class CommentService {
  static async list(songId: number): Promise<MusicComment[]> {
    if (!session.demo) { return HttpService.get<MusicComment[]>('/song/' + songId + '/comments'); }
    const prefs = await preferences.getPreferences(AppContext.context, { name: 'cloud_comments' });
    const stored = await prefs.get('song' + songId, '[]') as string;
    let own: MusicComment[] = [];
    try { own = JSON.parse(stored) as MusicComment[]; } catch (_) { own = []; }
    return own.concat(DemoData.comments(songId));
  }
  static async send(songId: number, content: string): Promise<MusicComment> {
    if (session.user?.role !== 'listener') { throw new Error('仅听众角色可发表评论'); }
    if (!content.trim() || content.trim().length > 200) { throw new Error('评论请输入 1～200 个字符'); }
    if (!session.demo) { const body: CommentBody = { content: content.trim() }; return HttpService.post<MusicComment>('/song/' + songId + '/comments', body); }
    const comment: MusicComment = { id: Date.now(), songId: songId, nickname: session.user.nickname, content: content.trim(), createdAt: Date.now() };
    const current = await CommentService.list(songId);
    const prefs = await preferences.getPreferences(AppContext.context, { name: 'cloud_comments' });
    await prefs.put('song' + songId, JSON.stringify([comment].concat(current.filter((item: MusicComment) => item.nickname !== '云间编辑')).slice(0, 100)));
    await prefs.flush(); return comment;
  }
}
