# 云间音乐｜HarmonyOS 手机与平板应用

ArkTS 原生播放器。迷你播放条与详情页共用 AVPlayer 实例。切换页面时保留曲目和进度，歌词随进度逐句高亮，离线评论通过 Preferences 保存在本机。

## 演示范围

完整工程使用 40 首本地曲目。此源码包保留 10 首原创合成器乐和 6 组歌单，每首 48 秒，配有演示用的时间轴字幕。其余 30 首外部歌曲、专辑图和转写歌词未随包分发。风景封面为 AI 生成图像。

## 启动

1. 将工程解压至英文路径，在 DevEco Studio 5.1 中打开工程根目录，安装 HarmonyOS 5.1.1（API 19）及依赖，完成 Sync。
2. 使用自己的开发签名。手机选择 default 产品与 entry 模块，平板选择 default 产品与 tablet 模块。API 17 平板模拟器可选 tabletDemo 产品。
3. 选择离线演示，使用内置演示账号 listener 或 operator，演示口令均为 123456。无需连接外部服务。
4. 打开歌单播放曲目，回到发现页观察迷你播放条，再点击进入播放详情，拖动进度条检查字幕定位。平板横屏可在双栏中浏览歌单并控制播放。

## 代码导航

- commons/src/main/ets/service/PlayerService.ets 管理共享播放队列、播放状态和进度。
- commons/src/main/ets/service/DemoData.ets 提供离线歌曲、字幕及歌单。
- features 下的 login、home 和 player 分别负责登录、发现与搜索、播放详情与评论。
- products/shared 连接各业务模块。entry 和 products/tablet 分别是手机和平板入口。

## 本地测试

在 Windows PowerShell 中使用 `./tools/verify.ps1 -DevEcoHome "D:\DevEco Studio"` 验证核心逻辑和模拟服务，按实际安装位置修改目录。使用 `./tools/build.ps1` 构建未签名的应用包。模拟服务测试不覆盖真机播放和联网服务。
