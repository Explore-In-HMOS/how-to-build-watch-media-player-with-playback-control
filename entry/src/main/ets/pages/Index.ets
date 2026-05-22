/**
 * Index.ets
 *
 * Main (and only) page of the Media Remote Controller watch app.
 * Displays now-playing metadata and provides playback control buttons.
 *
 * Architecture:
 *   - UI state is driven entirely by AVSessionController callbacks
 *   - User interactions send commands via AVSessionController.sendControlCommand
 *   - Provider updates state -> Controller receives events -> UI re-renders
 *
 * Wearable considerations:
 *   - Round-screen-friendly layout with compact spacing
 *   - All colors from $r('app.color.xxx'), all strings from $r('app.string.xxx')
 */
import { avSession } from '@kit.AVSessionKit';
import { MediaSessionManager, SessionCallbacks } from '../session/MediaSessionManager';


@Entry
@Component
struct Index {
  @State private trackTitle: string = '';
  @State private trackArtist: string = '';
  @State private trackDurationMs: number = 0;
  @State private currentPositionMs: number = 0;
  @State private isPlaying: boolean = false;
  private sessionManager: MediaSessionManager = new MediaSessionManager();

  async aboutToAppear(): Promise<void> {
    const context = this.getUIContext().getHostContext() as Context;

    const callbacks: SessionCallbacks = {
      onPlaybackStateChange: (state: avSession.AVPlaybackState): void => {
        this.handlePlaybackStateChange(state);
      },
      onMetadataChange: (metadata: avSession.AVMetadata): void => {
        this.handleMetadataChange(metadata);
      }
    };

    await this.sessionManager.initialise(context, callbacks);
  }

  async aboutToDisappear(): Promise<void> {
    await this.sessionManager.release();
  }

  private handlePlaybackStateChange(state: avSession.AVPlaybackState): void {
    if (state.state !== undefined) {
      this.isPlaying = state.state === avSession.PlaybackState.PLAYBACK_STATE_PLAY;
    }
    if (state.position !== undefined) {
      this.currentPositionMs = state.position.elapsedTime;
    }
  }

  private handleMetadataChange(metadata: avSession.AVMetadata): void {
    if (metadata.title !== undefined) {
      this.trackTitle = metadata.title;
    }
    if (metadata.artist !== undefined) {
      this.trackArtist = metadata.artist;
    }
    if (metadata.duration !== undefined) {
      this.trackDurationMs = metadata.duration;
    }
  }

  private async onPlayPause(): Promise<void> {
    const command: avSession.AVControlCommandType = this.isPlaying ? 'pause' : 'play';
    await this.sessionManager.sendCommand(command);
  }

  private async onNext(): Promise<void> {
    await this.sessionManager.sendCommand('playNext');
  }

  private async onPrevious(): Promise<void> {
    await this.sessionManager.sendCommand('playPrevious');
  }

  private formatTime(ms: number): string {
    const totalSeconds = Math.floor(ms / 1000);
    const minutes = Math.floor(totalSeconds / 60);
    const seconds = totalSeconds % 60;
    return `${minutes}:${seconds < 10 ? '0' : ''}${seconds}`;
  }

  build() {
    Column() {

      Column() {
        Text($r('app.string.icon_music_note'))
          .fontSize(28)
          .fontColor($r('app.color.album_art_icon'))
      }
      .width(72)
      .height(72)
      .borderRadius(36)
      .backgroundColor($r('app.color.album_art_bg'))
      .justifyContent(FlexAlign.Center)
      .margin({ top: 8 })

      Text(this.trackTitle || '')
        .fontSize(16)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.text_primary'))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('80%')
        .textAlign(TextAlign.Center)
        .margin({ top: 6 })

      Text(this.trackArtist || '')
        .fontSize(12)
        .fontColor($r('app.color.text_secondary'))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('70%')
        .textAlign(TextAlign.Center)
        .margin({ top: 2 })

      Text(`${this.formatTime(this.currentPositionMs)} / ${this.formatTime(this.trackDurationMs)}`)
        .fontSize(10)
        .fontColor($r('app.color.text_tertiary'))
        .margin({ top: 4 })

      Row() {
        Button($r('app.string.icon_previous'))
          .type(ButtonType.Circle)
          .width(40)
          .height(40)
          .fontSize(16)
          .fontColor($r('app.color.text_primary'))
          .backgroundColor($r('app.color.control_button_bg'))
          .onClick(async () => {
            await this.onPrevious();
          })

        Button(this.isPlaying ? $r('app.string.icon_pause') : $r('app.string.icon_play'))
          .type(ButtonType.Circle)
          .width(48)
          .height(48)
          .fontSize(20)
          .fontColor($r('app.color.text_primary'))
          .backgroundColor($r('app.color.play_button_bg'))
          .onClick(async () => {
            await this.onPlayPause();
          })

        Button($r('app.string.icon_next'))
          .type(ButtonType.Circle)
          .width(40)
          .height(40)
          .fontSize(16)
          .fontColor($r('app.color.text_primary'))
          .backgroundColor($r('app.color.control_button_bg'))
          .onClick(async () => {
            await this.onNext();
          })
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceEvenly)
      .margin({ top: 8, bottom:15 })

    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.page_background'))
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .padding({ left: 8, right: 8 })
  }
}
