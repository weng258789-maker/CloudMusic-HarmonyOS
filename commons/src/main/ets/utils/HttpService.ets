import { http } from '@kit.NetworkKit';
import { session } from '../store/Stores';
import { AppContext } from './AppContext';
import { Log } from './Log';
import { router } from '@kit.ArkUI';
interface ResponseEnvelope<T> { code: number; msg: string; data: T; }
export class HttpService {
  static async request<T>(method: http.RequestMethod, path: string, body?: Object): Promise<T> {
    const req = http.createHttp();
    let status: number = 0;
    let businessCode: number = -1;
    try {
      const response = await req.request(session.apiBase + path, {
        method: method, header: { 'Content-Type': 'application/json', 'Authorization': session.token ? 'Bearer ' + session.token : '' },
        extraData: body ? JSON.stringify(body) : '', connectTimeout: 8000, readTimeout: 15000
      });
      status = response.responseCode;
      if (response.responseCode === 401) { await HttpService.expire(); throw new Error('登录已过期，请重新登录'); }
      if (response.responseCode < 200 || response.responseCode >= 300) { throw new Error('HTTP ' + response.responseCode); }
      const payload = JSON.parse(response.result as string) as ResponseEnvelope<T>;
      businessCode = payload.code;
      if (payload.code === 401) { await HttpService.expire(); throw new Error('登录已过期，请重新登录'); }
      if (payload.code !== 0) { throw new Error(payload.msg || '服务暂时不可用'); }
      return payload.data;
    } catch (error) {
      Log.error('HTTP', method + ' ' + path.split('?')[0] + ' HTTP=' + status + ' code=' + businessCode);
      throw new Error((error as Error).message || '网络连接失败');
    } finally { req.destroy(); }
  }
  static get<T>(path: string): Promise<T> { return HttpService.request<T>(http.RequestMethod.GET, path); }
  private static async expire(): Promise<void> {
    await AppContext.clear();
    router.replaceUrl({ url: 'pages/Index' }).catch(() => Log.error('Auth', '返回登录页失败'));
  }
  static post<T>(path: string, body?: Object): Promise<T> { return HttpService.request<T>(http.RequestMethod.POST, path, body); }
}
