import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { session, playerStore } from '../store/Stores';
import { User } from '../model/Models';
export class AppContext {
  static context: common.UIAbilityContext;
  private static prefs: preferences.Preferences | null = null;
  static async init(context: common.UIAbilityContext): Promise<void> {
    AppContext.context = context;
    AppContext.prefs = await preferences.getPreferences(context, { name: 'cloud_music' });
    session.demo = await AppContext.prefs.get('demo', true) as boolean;
    session.apiBase = await AppContext.prefs.get('base', session.apiBase) as string;
    const token = await AppContext.prefs.get('token', '') as string;
    const user = await AppContext.prefs.get('user', '') as string;
    if (token && user) {
      try { session.user = JSON.parse(user) as User; session.token = token; } catch (_) { session.user = null; }
    }
    const favorites = await AppContext.prefs.get('favorites', '[]') as string;
    try { playerStore.favorites = JSON.parse(favorites) as number[]; } catch (_) { playerStore.favorites = []; }
    session.ready = true;
  }
  static async setSession(token: string, user: User): Promise<void> {
    await AppContext.prefs?.put('token', token);
    await AppContext.prefs?.put('user', JSON.stringify(user));
    await AppContext.prefs?.flush();
    session.token = token; session.user = user; session.error = '';
  }
  static async clear(): Promise<void> {
    session.token = ''; session.user = null;
    await AppContext.prefs?.delete('token'); await AppContext.prefs?.delete('user'); await AppContext.prefs?.flush();
  }
  static async configure(demo: boolean, base: string): Promise<void> {
    const value = base.trim().replace(/\/$/, '');
    if (!demo && !/^https:\/\/[^\s]+$/.test(value)) { throw new Error('请输入有效的 HTTPS 接口地址'); }
    await AppContext.clear(); session.demo = demo; session.apiBase = value;
    await AppContext.prefs?.put('demo', demo); await AppContext.prefs?.put('base', value); await AppContext.prefs?.flush();
  }
  static async saveFavorites(): Promise<void> {
    await AppContext.prefs?.put('favorites', JSON.stringify(playerStore.favorites)); await AppContext.prefs?.flush();
  }
}
