/**
 * MediaSessionManager.ets
 *
 * Manages the AVSession provider/controller lifecycle and AVPlayer audio playback.
 * AVSession state is driven by actual AVPlayer events:
 *   - Play/Pause controls the AVPlayer
 *   - AVPlayer's timeUpdate drives position in AVPlaybackState
 *   - Track end (via stateChange 'completed') auto-advances to next track
 *   - Seek commands forwarded to AVPlayer.seek()
 */
import { avSession } from '@kit.AVSessionKit';
import { media } from '@kit.MediaKit';
import { audio } from '@kit.AudioKit';
import { image } from '@kit.ImageKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { MOCK_TRACKS, TrackInfo } from '../model/MockTrackData';
import { Constants } from '../common/Constants';

enum AVPlayerState {
  IDLE        = 'idle',
  INITIALIZED = 'initialized',
  PREPARED    = 'prepared',
  PLAYING     = 'playing',
  PAUSED      = 'paused',
  COMPLETED   = 'completed',
  STOPPED     = 'stopped',
  RELEASED    = 'released',
  ERROR       = 'error'
}

/** Callback signatures for UI updates */
export interface SessionCallbacks {
  onPlaybackStateChange: (state: avSession.AVPlaybackState) => void;
  onMetadataChange: (metadata: avSession.AVMetadata) => void;
}

export class MediaSessionManager {
  private session: avSession.AVSession | null = null;
  private controller: avSession.AVSessionController | null = null;
  private avPlayer: media.AVPlayer | null = null;
  private currentTrackIndex: number = 0;
  private isPlaying: boolean = false;
  private currentPositionMs: number = 0;
  private callbacks: SessionCallbacks | null = null;
  private context: Context | null = null;

  async initialise(context: Context, callbacks: SessionCallbacks): Promise<void> {
    this.callbacks = callbacks;
    this.context = context;
    try {
      // Step 1 — Create AVPlayer
      this.avPlayer = await media.createAVPlayer();
      this.registerPlayerListeners();
      console.info(`${Constants.LOG_TAG} AVPlayer created`);

      // Step 2 — Create AVSession (provider)
      this.session = await avSession.createAVSession(context, Constants.SESSION_TAG, 'audio');
      console.info(`${Constants.LOG_TAG} Session created: ${this.session.sessionId}`);

      // Step 3 — Set initial metadata & playback state
      await this.applyMetadata(MOCK_TRACKS[this.currentTrackIndex]);
      await this.applyPlaybackState();

      // Step 4 — Register provider-side command listeners
      this.registerProviderListeners();

      // Step 5 — Activate the session
      await this.session.activate();
      console.info(`${Constants.LOG_TAG} Session activated`);

      // Step 6 — Obtain AVSessionController
      this.controller = await this.session.getController();
      console.info(`${Constants.LOG_TAG} Controller obtained: ${this.controller.sessionId}`);

      // Step 7 — Subscribe to controller events for reactive UI
      this.registerControllerListeners();

      // Step 8 — Read initial state via controller
      const initialState = await this.controller.getAVPlaybackState();
      callbacks.onPlaybackStateChange(initialState);

      const initialMetadata = await this.controller.getAVMetadata();
      callbacks.onMetadataChange(initialMetadata);

      // Step 9 — Load the first track into AVPlayer
      await this.loadTrack(MOCK_TRACKS[this.currentTrackIndex]);

    } catch (err) {
      const error = err as BusinessError;
      console.error(
        `${Constants.LOG_TAG} Initialise failed: code=${error.code}, msg=${error.message}`
      );

      await this.release();
    }
  }

  async sendCommand(command: avSession.AVControlCommandType, param?: number): Promise<void> {
    if (!this.controller) {
      return;
    }
    try {
      const cmd: avSession.AVControlCommand = param !== undefined
        ? { command: command, parameter: param }
        : { command: command };
      await this.controller.sendControlCommand(cmd);
      console.info(`${Constants.LOG_TAG} Command sent: ${command}`);
    } catch (err) {
      const error = err as BusinessError;
      console.error(
        `${Constants.LOG_TAG} sendCommand(${command}) failed: code=${error.code}, msg=${error.message}`
      );
    }
  }

  async release(): Promise<void> {
    try {
      if (this.avPlayer) {
        await this.avPlayer.release();
        this.avPlayer = null;
        console.info(`${Constants.LOG_TAG} AVPlayer released`);
      }
      if (this.controller) {
        this.controller.off('playbackStateChange');
        this.controller.off('metadataChange');
      }
      if (this.session) {
        this.session.off('play');
        this.session.off('pause');
        this.session.off('stop');
        this.session.off('playNext');
        this.session.off('playPrevious');
        this.session.off('seek');
        await this.session.destroy();
        console.info(`${Constants.LOG_TAG} Session destroyed`);
      }
    } catch (err) {
      const error = err as BusinessError;
      console.error(`${Constants.LOG_TAG} Release failed: code=${error.code}, msg=${error.message}`);
    }
    this.session = null;
    this.controller = null;
    this.callbacks = null;
    this.context = null;
  }

  getCurrentTrackIndex(): number {
    return this.currentTrackIndex;
  }

  getTrackCount(): number {
    return MOCK_TRACKS.length;
  }

  private async loadTrack(track: TrackInfo): Promise<void> {
    if (!this.avPlayer || !this.context) {
      return;
    }
    try {

      if (this.avPlayer) {
        await this.avPlayer.reset();
      }
      const resourceManager = this.context.resourceManager;
      const rawFd = await resourceManager.getRawFd(track.rawFileName);
      this.avPlayer.fdSrc = {
        fd: rawFd.fd,
        offset: rawFd.offset,
        length: rawFd.length
      };
      console.info(`${Constants.LOG_TAG} Track fdSrc set: ${track.rawFileName}`);
    } catch (err) {
      const error = err as BusinessError;
      console.error(`${Constants.LOG_TAG} loadTrack failed: code=${error.code}, msg=${error.message}`);
    }
  }

  private registerPlayerListeners(): void {
    if (!this.avPlayer) {
      return;
    }

    this.avPlayer.on('timeUpdate', async (timeMs: number) => {
      this.currentPositionMs = timeMs;
      await this.applyPlaybackState();
    });

    this.avPlayer.on('stateChange', async (state: string) => {
      console.info(`${Constants.LOG_TAG} AVPlayer state: ${state}`);
      switch (state) {
        case AVPlayerState.INITIALIZED:
          if (this.avPlayer) {
            await this.avPlayer.prepare();
            console.info(`${Constants.LOG_TAG} Player prepare() called`);
          }
          break;
        case AVPlayerState.PREPARED:
          if (this.isPlaying && this.avPlayer) {
            await this.avPlayer.play();
          }
          break;
        case AVPlayerState.COMPLETED:
          this.currentTrackIndex = (this.currentTrackIndex + 1) % MOCK_TRACKS.length;
          this.currentPositionMs = 0;
          await this.applyMetadata(MOCK_TRACKS[this.currentTrackIndex]);
          await this.applyPlaybackState();
          await this.loadTrack(MOCK_TRACKS[this.currentTrackIndex]);
          break;
        case AVPlayerState.ERROR:
          console.error(`${Constants.LOG_TAG} AVPlayer entered error state`);
          this.isPlaying = false;
          await this.applyPlaybackState();
          break;
      }
    });

    this.avPlayer.on('error', (err: BusinessError) => {
      console.error(`${Constants.LOG_TAG} AVPlayer error: code=${err.code}, msg=${err.message}`);
    });

    this.avPlayer.on('audioInterrupt', async (interruptEvent: audio.InterruptEvent) => {
      console.info(
        `${Constants.LOG_TAG} audioInterrupt: force=${interruptEvent.forceType}, hint=${interruptEvent.hintType}`
      );
      if (interruptEvent.forceType === audio.InterruptForceType.INTERRUPT_FORCE) {
        switch (interruptEvent.hintType) {
          case audio.InterruptHint.INTERRUPT_HINT_PAUSE:
          case audio.InterruptHint.INTERRUPT_HINT_STOP:
            // System forcibly paused/stopped — sync our state flag
            this.isPlaying = false;
            await this.applyPlaybackState();
            break;
          case audio.InterruptHint.INTERRUPT_HINT_DUCK:
            console.info(`${Constants.LOG_TAG} Volume ducked by system`);
            break;
          case audio.InterruptHint.INTERRUPT_HINT_UNDUCK:
            console.info(`${Constants.LOG_TAG} Volume restored by system`);
            break;
          default:
            break;
        }
      } else if (interruptEvent.forceType === audio.InterruptForceType.INTERRUPT_SHARE) {
        if (interruptEvent.hintType === audio.InterruptHint.INTERRUPT_HINT_RESUME) {
          const canResume = this.avPlayer &&
            this.avPlayer.state === AVPlayerState.PAUSED;
          if (this.isPlaying && canResume) {
            await this.avPlayer!.play();
          }
        }
      }
    });

    this.avPlayer.on('audioOutputDeviceChangeWithInfo', async () => {
      console.info(`${Constants.LOG_TAG} Audio output device changed`);
      const isCurrentlyPlaying = this.avPlayer &&
        this.avPlayer.state === AVPlayerState.PLAYING;
      if (this.isPlaying && isCurrentlyPlaying) {
        this.isPlaying = false;
        await this.avPlayer!.pause();
        await this.applyPlaybackState();
      }
    });
  }

  private async applyMetadata(track: TrackInfo): Promise<void> {
    if (!this.session || !this.context) {
      return;
    }

    let coverImage: image.PixelMap | undefined;
    try {
      const resourceManager = this.context.resourceManager;
      const rawFd = await resourceManager.getRawFd(track.mediaImage);
      const imageSource = image.createImageSource(rawFd.fd);
      coverImage = await imageSource.createPixelMap();
      imageSource.release();
    } catch (err) {
      const error = err as BusinessError;
      console.warn(
        `${Constants.LOG_TAG} Album art load failed: code=${error.code}, msg=${error.message}`
      );
    }

    const metadata: avSession.AVMetadata = {
      assetId: track.assetId,
      title: track.title,
      artist: track.artist,
      subtitle: track.artist,
      mediaImage: coverImage,
      duration: track.duration
    };
    await this.session.setAVMetadata(metadata);
    console.info(`${Constants.LOG_TAG} Metadata set: ${track.title} - ${track.artist}`);
  }

  private async applyPlaybackState(): Promise<void> {
    if (!this.session) {
      return;
    }
    const state: avSession.AVPlaybackState = {
      state: this.isPlaying
        ? avSession.PlaybackState.PLAYBACK_STATE_PLAY
        : avSession.PlaybackState.PLAYBACK_STATE_PAUSE,
      speed: 1.0,
      position: {
        elapsedTime: this.currentPositionMs,
        updateTime: new Date().getTime()
      },
      isFavorite: false
    };
    await this.session.setAVPlaybackState(state);
  }

  private registerProviderListeners(): void {
    if (!this.session) {
      return;
    }

    this.session.on('play', async () => {
      console.info(`${Constants.LOG_TAG} Provider received: play`);
      this.isPlaying = true;
      const isReadyToPlay = this.avPlayer &&
        (this.avPlayer.state === AVPlayerState.PREPARED ||
          this.avPlayer.state === AVPlayerState.PAUSED);
      if (isReadyToPlay) {
        await this.avPlayer!.play();
      }
      await this.applyPlaybackState();
    });

    this.session.on('pause', async () => {
      console.info(`${Constants.LOG_TAG} Provider received: pause`);
      this.isPlaying = false;
      if (this.avPlayer && this.avPlayer.state === AVPlayerState.PLAYING) {
        await this.avPlayer.pause();
      }
      await this.applyPlaybackState();
    });

    this.session.on('stop', async () => {
      console.info(`${Constants.LOG_TAG} Provider received: stop`);
      this.isPlaying = false;
      const isStoppable = this.avPlayer &&
        this.avPlayer.state !== AVPlayerState.IDLE &&
        this.avPlayer.state !== AVPlayerState.STOPPED &&
        this.avPlayer.state !== AVPlayerState.RELEASED;
      if (isStoppable) {
        await this.avPlayer!.stop();
      }
      this.currentPositionMs = 0;
      await this.applyPlaybackState();
    });

    this.session.on('playNext', async () => {
      console.info(`${Constants.LOG_TAG} Provider received: playNext`);
      this.currentTrackIndex = (this.currentTrackIndex + 1) % MOCK_TRACKS.length;
      this.currentPositionMs = 0;
      await this.applyMetadata(MOCK_TRACKS[this.currentTrackIndex]);
      await this.applyPlaybackState();
      await this.loadTrack(MOCK_TRACKS[this.currentTrackIndex]);
    });

    this.session.on('playPrevious', async () => {
      console.info(`${Constants.LOG_TAG} Provider received: playPrevious`);
      this.currentTrackIndex =
        (this.currentTrackIndex - 1 + MOCK_TRACKS.length) % MOCK_TRACKS.length;
      this.currentPositionMs = 0;
      await this.applyMetadata(MOCK_TRACKS[this.currentTrackIndex]);
      await this.applyPlaybackState();
      await this.loadTrack(MOCK_TRACKS[this.currentTrackIndex]);
    });

    this.session.on('seek', async (time: number) => {
      console.info(`${Constants.LOG_TAG} Provider received: seek to ${time}ms`);
      const track = MOCK_TRACKS[this.currentTrackIndex];
      const clampedTime = Math.min(Math.max(time, 0), track.duration);
      this.currentPositionMs = clampedTime;
      const isSeekable = this.avPlayer &&
        (this.avPlayer.state === AVPlayerState.PLAYING ||
          this.avPlayer.state === AVPlayerState.PAUSED  ||
          this.avPlayer.state === AVPlayerState.PREPARED);
      if (isSeekable) {
        await this.avPlayer!.seek(clampedTime);
      }
      await this.applyPlaybackState();
    });
  }

  private registerControllerListeners(): void {
    if (!this.controller || !this.callbacks) {
      return;
    }

    const cbs = this.callbacks;

    this.controller.on('playbackStateChange', 'all',
      (state: avSession.AVPlaybackState) => {
        console.info(`${Constants.LOG_TAG} Controller event: playbackStateChange`);
        cbs.onPlaybackStateChange(state);
      }
    );

    this.controller.on('metadataChange', 'all',
      (metadata: avSession.AVMetadata) => {
        console.info(`${Constants.LOG_TAG} Controller event: metadataChange`);
        cbs.onMetadataChange(metadata);
      }
    );
  }
}