import { AppContext, HttpService, LoginResp, User, session } from '@cloud/commons';
interface Credentials { account: string; password: string; }
export class AuthService {
  static async login(account: string, password: string): Promise<void> {
    if (session.demo) {
      if (!['listener', 'operator'].includes(account) || password !== '123456') { throw new Error('账号或密码不正确'); }
      const user: User = { id: account === 'operator' ? 2 : 1, nickname: account === 'operator' ? '云间内容运营' : '音乐漫游者', avatarUrl: '', role: account === 'operator' ? 'operator' : 'listener', vipLevel: 0 };
      await AppContext.setSession('local-demo-' + account, user); return;
    }
    const credentials: Credentials = { account: account, password: password };
    const result = await HttpService.post<LoginResp>('/auth/login', credentials);
    if (!result.token || !result.user || !['listener', 'operator'].includes(result.user.role)) { throw new Error('登录响应格式不正确'); }
    await AppContext.setSession(result.token, result.user);
  }
}
