import { session, AppContext } from '@cloud/commons';
import { AuthService } from '../service/AuthService';

@ComponentV2
export struct LoginPanel {
  @Local account: string = 'listener';
  @Local password: string = '123456';
  @Local loading: boolean = false;
  @Local error: string = '';
  @Local settings: boolean = false;
  @Local demo: boolean = true;
  @Local base: string = '';
  aboutToAppear(): void { this.demo = session.demo; this.base = session.apiBase; }
  private async login(): Promise<void> {
    if (!this.account.trim() || !this.password) { this.error = '请输入账号和密码'; return; }
    this.loading = true; this.error = '';
    try { await AuthService.login(this.account.trim(), this.password); }
    catch (error) { this.error = (error as Error).message; }
    finally { this.loading = false; }
  }
  private async save(): Promise<void> {
    try { await AppContext.configure(this.demo, this.base); this.settings = false; this.error = ''; }
    catch (error) { this.error = (error as Error).message; }
  }
  build() {
    Scroll() {
      Column({ space: 22 }) {
        Row() { Text('云间').fontSize(23).fontWeight(FontWeight.Bold).fontColor('#C5EBD7'); Blank(); Text('CLOUD MUSIC').fontSize(10).letterSpacing(3).fontColor('#87A999') }.width('100%')
        Stack() {
          Circle().width(172).height(172).fill('#214B3C')
          Circle().width(130).height(130).fill('#2C604B')
          Text('♫').fontSize(80).fontColor('#B7EACD')
        }.margin({ top: 32, bottom: 12 })
        Column({ space: 12 }) {
          Text('每一种心情，\n都有自己的旋律。').fontSize(30).lineHeight(43).fontWeight(FontWeight.Bold).fontColor('#F2F7F2').width('100%')
          Text('登录云间，开始今天的音乐漫游').fontSize(13).fontColor('#91A69B').width('100%')
        }
        if (this.settings) {
          Column({ space: 16 }) {
            Row() { Text('离线演示').fontColor('#E5F1E9'); Blank(); Toggle({ type: ToggleType.Switch, isOn: this.demo }).selectedColor('#A8E5C8').onChange((value: boolean) => this.demo = value) }.width('100%')
            TextInput({ text: this.base, placeholder: '教师提供的 HTTPS API 地址' }).fontColor('#E9F2EC').backgroundColor('#22382E').onChange((value: string) => this.base = value)
            Text('联网模式按接口契约调用服务。离线模式包含10 首原创示例音频，评论仅保存在本机。').fontSize(12).fontColor('#A1B7AA').lineHeight(20)
            Button('保存连接设置').width('100%').backgroundColor('#B3E6C9').fontColor('#123A2A').onClick(() => this.save())
          }.padding(20).backgroundColor('#192E24').borderRadius(20)
        } else {
          Column({ space: 14 }) {
            TextInput({ text: this.account, placeholder: '账号' }).height(52).backgroundColor('#1D3328').fontColor('#EDF6EE').placeholderColor('#7E9C8B').onChange((value: string) => this.account = value)
            TextInput({ text: this.password, placeholder: '密码' }).height(52).type(InputType.Password).backgroundColor('#1D3328').fontColor('#EDF6EE').placeholderColor('#7E9C8B').onChange((value: string) => this.password = value)
            Button(this.loading ? '正在登录…' : '开启音乐之旅  →').height(52).width('100%').backgroundColor('#B3E6C9').fontColor('#133B2A').fontWeight(FontWeight.Bold).enabled(!this.loading).onClick(() => this.login())
            Row({ space: 12 }) {
              Button('听众账号').backgroundColor('#243D30').fontColor('#BDD7C8').fontSize(12).onClick(() => { this.account = 'listener'; this.password = '123456'; })
              Button('运营账号').backgroundColor('#243D30').fontColor('#BDD7C8').fontSize(12).onClick(() => { this.account = 'operator'; this.password = '123456'; })
            }
            Text('演示密码 123456').fontColor('#829E8D').fontSize(11)
          }.width('100%')
        }
        if (this.error) { Text(this.error).fontColor('#F4AD9A').fontSize(12).width('100%') }
        Text(session.demo ? '● 本地曲库 · 离线播放' : '● 教师后端 · 在线模式').fontColor('#9FB6A7').fontSize(11)
        Button(this.settings ? '返回登录' : '连接设置').backgroundColor(Color.Transparent).fontColor('#B1CDBC').fontSize(12).onClick(() => this.settings = !this.settings)
      }.padding({ left: 28, right: 28, top: 30, bottom: 30 }).width('100%').constraintSize({ maxWidth: 480 })
    }.width('100%').height('100%').backgroundColor('#10251B')
  }
}
