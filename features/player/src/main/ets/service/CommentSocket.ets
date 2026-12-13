import { webSocket } from '@kit.NetworkKit';
import { SocketMessage, MusicComment, session, Log } from '@cloud/commons';
export class CommentSocket {
  private ws: webSocket.WebSocket | null = null;
  private heartbeat: number = -1;
  private reconnect: number = -1;
  private retry: number = 0;
  private generation: number = 0;
  private stopped: boolean = true;
  private lastReceived: number = 0;
  onComment: (comment: MusicComment) => void = () => {};
  onPosition: (position: number) => void = () => {};
  onStatus: (status: string) => void = () => {};
  connect(songId: number): void {
    this.close(); this.stopped = false; this.retry = 0;
    const generation = this.generation;
    this.open(songId, generation);
  }
  private open(songId: number, generation: number): void {
    if (this.stopped || generation !== this.generation) { return; }
    this.clearTimers(); this.onStatus('正在连接');
    const ws = webSocket.createWebSocket(); this.ws = ws;
    ws.on('open', () => {
      if (generation !== this.generation || this.stopped || this.ws !== ws) { return; }
      this.retry = 0; this.lastReceived = Date.now(); this.onStatus('实时连接');
      ws.send(JSON.stringify({ type: 'sub', topic: 'comment.' + songId })).catch(() => this.lost(songId, generation, ws));
      ws.send(JSON.stringify({ type: 'sub', topic: 'lyric.' + songId })).catch(() => {});
      this.heartbeat = setInterval(() => {
        if (Date.now() - this.lastReceived > 45000) { this.lost(songId, generation, ws); return; }
        ws.send('{"type":"ping"}').catch(() => this.lost(songId, generation, ws));
      }, 20000);
    });
    ws.on('message', (_, data: string | ArrayBuffer) => {
      if (generation !== this.generation || this.stopped || this.ws !== ws || typeof data !== 'string') { return; }
      this.lastReceived = Date.now();
      try {
        const message = JSON.parse(data) as SocketMessage;
        if (message.type === 'comment' && message.data?.songId === songId) { this.onComment(message.data); }
        if (message.type === 'lyric' && message.songId === songId && typeof message.positionMs === 'number') { this.onPosition(message.positionMs); }
      } catch (_) { Log.error('Socket', '忽略无效消息'); }
    });
    ws.on('close', () => this.lost(songId, generation, ws));
    ws.on('error', () => this.lost(songId, generation, ws));
    ws.connect(session.apiBase.replace(/^https:/, 'wss:') + '/ws', { header: { Authorization: 'Bearer ' + session.token } }).catch(() => this.lost(songId, generation, ws));
  }
  private lost(songId: number, generation: number, ws: webSocket.WebSocket): void {
    if (this.stopped || generation !== this.generation || this.ws !== ws) { return; }
    this.ws = null; this.clearTimers(); ws.close().catch(() => {}); ws.off('open'); ws.off('message'); ws.off('close'); ws.off('error');
    const delay = Math.min(30000, 1000 * Math.pow(2, this.retry++)); this.onStatus('断线重连中');
    this.reconnect = setTimeout(() => this.open(songId, generation), delay);
  }
  private clearTimers(): void {
    if (this.heartbeat !== -1) { clearInterval(this.heartbeat); this.heartbeat = -1; }
    if (this.reconnect !== -1) { clearTimeout(this.reconnect); this.reconnect = -1; }
  }
  close(): void {
    this.stopped = true; ++this.generation; this.clearTimers();
    const ws = this.ws; this.ws = null;
    if (ws) { ws.off('open'); ws.off('message'); ws.off('close'); ws.off('error'); ws.close().catch(() => {}); }
  }
}
