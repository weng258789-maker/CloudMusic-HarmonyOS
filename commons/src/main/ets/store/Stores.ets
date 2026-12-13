import { Song, User } from '../model/Models';
@ObservedV2
export class SessionStore {
  @Trace ready: boolean = false;
  @Trace user: User | null = null;
  @Trace token: string = '';
  @Trace demo: boolean = true;
  @Trace apiBase: string = '';
  @Trace error: string = '';
}
@ObservedV2
export class PlayerStore {
  @Trace current: Song | null = null;
  @Trace queue: Song[] = [];
  @Trace index: number = 0;
  @Trace isPlaying: boolean = false;
  @Trace positionMs: number = 0;
  @Trace durationMs: number = 0;
  @Trace status: string = 'idle';
  @Trace error: string = '';
  @Trace mode: number = 0;
  @Trace favorites: number[] = [];
  get percent(): number { return this.durationMs > 0 ? this.positionMs / this.durationMs * 100 : 0; }
}
export const session: SessionStore = new SessionStore();
export const playerStore: PlayerStore = new PlayerStore();
