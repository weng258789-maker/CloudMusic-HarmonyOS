import { UIAbility, ConfigurationConstant } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';
import { AppContext, PlayerService, Log, session } from '@cloud/commons';
export default class EntryAbility extends UIAbility {
  onCreate(): void { this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_DARK); }
  async onWindowStageCreate(stage: window.WindowStage): Promise<void> {
    try { await AppContext.init(this.context); }
    catch (_) { session.ready = true; Log.error('Session', '会话存储初始化失败'); }
    stage.loadContent('pages/Index').catch(() => Log.error('Launch', '页面加载失败'));
  }
  onDestroy(): void { PlayerService.release().catch(() => Log.error('Player', '资源释放失败')); }
}
