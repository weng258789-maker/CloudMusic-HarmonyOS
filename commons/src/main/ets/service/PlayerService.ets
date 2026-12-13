import { media } from '@kit.MediaKit';
import { audio } from '@kit.AudioKit';
import { avSession } from '@kit.AVSessionKit';
import { backgroundTaskManager } from '@kit.BackgroundTasksKit';
import { wantAgent } from '@kit.AbilityKit';
import { resourceManager } from '@kit.LocalizationKit';
import { Song } from '../model/Models';
import { playerStore } from '../store/Stores';
import { AppContext } from '../utils/AppContext';
import { Log } from '../utils/Log';

// A single engine is shared by every screen. Sources change only through this serialized queue.
export class PlayerService {
  private static player: media.AVPlayer | null = null;
  private static initialization: Promise<void> | null = null;
  private static operations: Promise<void> = Promise.resolve();
  private static generation: number = 0;
  private static desiredPlaying: boolean = false;
  private static switching: boolean = false;
  private static rawPath: string = '';
  private static av: avSession.AVSession | null = null;
  private static background: boolean = false;
  private static backgroundQueue: Promise<void> = Promise.resolve();

  private static async init(): Promise<void> {
    if (PlayerService.player) { return; }
    if (PlayerService.initialization) { return PlayerService.initialization; }
    PlayerService.initialization = PlayerService.create();
    try { await PlayerService.initialization; } finally { PlayerService.initialization = null; }
  }

  private static async create(): Promise<void> {
    const p = await media.createAVPlayer();
    PlayerService.player = p;
    p.on('stateChange', (state: string) => {
      if (PlayerService.switching || PlayerService.player !== p) { return; }
      playerStore.status = state;
      playerStore.isPlaying = state === 'playing';
      Log.info('Player', 'state=' + state);
      if (state === 'playing' && !PlayerService.desiredPlaying) { p.pause().catch((e: Error) => PlayerService.fail(e)); }
      if (state === 'paused' && PlayerService.desiredPlaying) { p.play().catch((e: Error) => PlayerService.fail(e)); }
      if (state === 'initialized') {
        p.audioRendererInfo = { usage: audio.StreamUsage.STREAM_USAGE_MUSIC, rendererFlags: 0 };
        p.prepare().catch((e: Error) => PlayerService.fail(e));
      } else if (state === 'prepared') {
        playerStore.durationMs = p.duration;
        if (PlayerService.desiredPlaying) { p.play().catch((e: Error) => PlayerService.fail(e)); }
      } else if (state === 'completed') {
        PlayerService.next(true);
      }
      PlayerService.syncSession();
      PlayerService.updateBackground();
    });
    p.on('timeUpdate', (time: number) => { if (!PlayerService.switching) { playerStore.positionMs = time; } });
    p.on('durationUpdate', (duration: number) => { if (!PlayerService.switching) { playerStore.durationMs = duration; } });
    p.on('seekDone', (time: number) => { if (!PlayerService.switching) { playerStore.positionMs = time; PlayerService.syncSession(); } });
    p.on('error', (error: Error) => { if (!PlayerService.switching) { PlayerService.fail(error); } });
    p.on('audioInterrupt', (event: audio.InterruptEvent) => {
      if (event.hintType === audio.InterruptHint.INTERRUPT_HINT_PAUSE || event.hintType === audio.InterruptHint.INTERRUPT_HINT_STOP) {
        PlayerService.pause();
      }
    });
    try {
      const av = await avSession.createAVSession(AppContext.context, 'CloudMusic', 'audio');
      PlayerService.av = av;
      av.on('play', () => PlayerService.resume());
      av.on('pause', () => PlayerService.pause());
      av.on('playNext', () => PlayerService.next());
      av.on('playPrevious', () => PlayerService.previous());
      av.on('seek', (position: number) => PlayerService.seek(position));
      await av.activate();
    } catch (_) { Log.error('AVSession', '系统媒体会话不可用'); }
  }

  static playQueue(songs: Song[], index: number = 0): void {
    if (songs.length === 0) { return; }
    playerStore.queue = songs.slice();
    playerStore.index = Math.max(0, Math.min(index, songs.length - 1));
    PlayerService.load(songs[playerStore.index]);
  }

  private static load(song: Song): void {
    const generation = ++PlayerService.generation;
    PlayerService.desiredPlaying = true;
    playerStore.current = song; playerStore.positionMs = 0; playerStore.durationMs = song.duration;
    playerStore.isPlaying = false; playerStore.status = 'loading'; playerStore.error = '';
    PlayerService.operations = PlayerService.operations.then(async () => {
      if (generation !== PlayerService.generation) { return; }
      await PlayerService.init();
      const p = PlayerService.player;
      if (!p || generation !== PlayerService.generation) { return; }
      PlayerService.switching = true;
      await p.reset();
      await PlayerService.closeRaw();
      if (generation !== PlayerService.generation) { PlayerService.switching = false; return; }
      if (/^https:\/\//.test(song.playUrl)) {
        PlayerService.switching = false;
        p.url = song.playUrl;
      } else if (/^(demo\d\.wav|audio\/track_\d+\.mp3)$/.test(song.playUrl)) {
        const fd: resourceManager.RawFileDescriptor = await AppContext.context.resourceManager.getRawFd(song.playUrl);
        PlayerService.rawPath = song.playUrl;
        if (generation !== PlayerService.generation) { await PlayerService.closeRaw(); PlayerService.switching = false; return; }
        PlayerService.switching = false;
        p.fdSrc = { fd: fd.fd, offset: fd.offset, length: fd.length };
      } else { throw new Error('音频地址须为 HTTPS 或内置音频资源'); }
    }).catch((error: Error) => { PlayerService.switching = false; if (generation === PlayerService.generation) { PlayerService.fail(error); } });
  }

  static toggle(): void {
    if (!playerStore.current) { return; }
    if (playerStore.status === 'error') { PlayerService.load(playerStore.current); return; }
    if (PlayerService.desiredPlaying) { PlayerService.pause(); } else { PlayerService.resume(); }
  }
  static pause(): void {
    PlayerService.desiredPlaying = false;
    if (PlayerService.player?.state === 'playing') { PlayerService.player.pause().catch((e: Error) => PlayerService.fail(e)); }
  }
  static resume(): void {
    PlayerService.desiredPlaying = true;
    const p = PlayerService.player;
    if (p && ['paused', 'prepared', 'completed'].includes(p.state)) { p.play().catch((e: Error) => PlayerService.fail(e)); }
  }
  static seek(ms: number): void {
    const p = PlayerService.player;
    if (p && ['playing', 'paused', 'prepared', 'completed'].includes(p.state)) {
      const position = Math.max(0, Math.min(ms, playerStore.durationMs));
      p.seek(position, media.SeekMode.SEEK_CLOSEST); playerStore.positionMs = position;
    }
  }
  static next(completed: boolean = false): void {
    const size = playerStore.queue.length;
    if (!size) { return; }
    let index = (playerStore.index + 1) % size;
    if (playerStore.mode === 1 && completed) { index = playerStore.index; }
    if (playerStore.mode === 2 && size > 1) { index = (playerStore.index + 1 + Math.floor(Math.random() * (size - 1))) % size; }
    playerStore.index = index; PlayerService.load(playerStore.queue[index]);
  }
  static previous(): void {
    const size = playerStore.queue.length; if (!size) { return; }
    playerStore.index = (playerStore.index + size - 1) % size; PlayerService.load(playerStore.queue[playerStore.index]);
  }
  static favorite(id: number): void {
    playerStore.favorites = playerStore.favorites.includes(id) ? playerStore.favorites.filter((item: number) => item !== id) : playerStore.favorites.concat([id]);
    AppContext.saveFavorites().catch(() => Log.error('Favorites', '收藏保存失败'));
  }
  static cycleMode(): void { playerStore.mode = (playerStore.mode + 1) % 3; }
  private static fail(error: Error): void {
    playerStore.error = error.message || '音频播放失败，请重试'; playerStore.status = 'error'; playerStore.isPlaying = false;
    PlayerService.desiredPlaying = false;
    Log.error('Player', '播放失败'); PlayerService.updateBackground();
  }
  private static syncSession(): void {
    const song = playerStore.current; const av = PlayerService.av;
    if (!song || !av) { return; }
    av.setAVMetadata({ assetId: song.id.toString(), title: song.title, artist: song.artist, duration: playerStore.durationMs }).catch(() => {});
    av.setAVPlaybackState({ state: playerStore.isPlaying ? avSession.PlaybackState.PLAYBACK_STATE_PLAY : avSession.PlaybackState.PLAYBACK_STATE_PAUSE,
      position: { elapsedTime: playerStore.positionMs, updateTime: Date.now() }, speed: 1 }).catch(() => {});
  }
  private static updateBackground(): void {
    PlayerService.backgroundQueue = PlayerService.backgroundQueue.then(async () => {
      if (playerStore.isPlaying && !PlayerService.background) {
        const agent = await wantAgent.getWantAgent({ wants: [{ bundleName: AppContext.context.abilityInfo.bundleName, abilityName: 'EntryAbility' }],
          operationType: wantAgent.OperationType.START_ABILITY, requestCode: 0, wantAgentFlags: [wantAgent.WantAgentFlags.UPDATE_PRESENT_FLAG] });
        await PlayerService.av?.setLaunchAbility(agent);
        await backgroundTaskManager.startBackgroundRunning(AppContext.context, backgroundTaskManager.BackgroundMode.AUDIO_PLAYBACK, agent);
        PlayerService.background = true;
      } else if (!playerStore.isPlaying && PlayerService.background) {
        await backgroundTaskManager.stopBackgroundRunning(AppContext.context); PlayerService.background = false;
      }
    }).catch(() => Log.error('Background', '后台音频任务申请失败，请在设备验证权限与通知设置'));
  }
  private static async closeRaw(): Promise<void> {
    if (PlayerService.rawPath) { await AppContext.context.resourceManager.closeRawFd(PlayerService.rawPath); PlayerService.rawPath = ''; }
  }
  static async release(): Promise<void> {
    ++PlayerService.generation; PlayerService.desiredPlaying = false;
    await PlayerService.operations;
    PlayerService.switching = true;
    const p = PlayerService.player; PlayerService.player = null;
    if (p) { await p.release(); }
    await PlayerService.closeRaw();
    await PlayerService.av?.destroy(); PlayerService.av = null;
    playerStore.isPlaying = false; playerStore.current = null; playerStore.queue = []; playerStore.status = 'idle';
    PlayerService.updateBackground(); await PlayerService.backgroundQueue;
    PlayerService.switching = false;
  }
}
