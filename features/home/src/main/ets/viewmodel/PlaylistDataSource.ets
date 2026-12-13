import { Playlist } from '@cloud/commons';
export class PlaylistDataSource implements IDataSource {
  private data: Playlist[] = [];
  private listeners: DataChangeListener[] = [];
  totalCount(): number { return this.data.length; }
  getData(index: number): Playlist { return this.data[index]; }
  registerDataChangeListener(listener: DataChangeListener): void { if (!this.listeners.includes(listener)) { this.listeners.push(listener); } }
  unregisterDataChangeListener(listener: DataChangeListener): void { const index = this.listeners.indexOf(listener); if (index >= 0) { this.listeners.splice(index, 1); } }
  reset(data: Playlist[]): void { this.data = data; this.listeners.forEach((listener: DataChangeListener) => listener.onDataReloaded()); }
}
