import { Constants } from '../common/Constants';

export interface TrackInfo {
  assetId: string;
  title: string;
  artist: string;
  duration: number;
  mediaImage: string;
  rawFileName: string;
}

export const MOCK_TRACKS: TrackInfo[] = [
  {
    assetId: '001',
    title: 'Morning Run',
    artist: 'BeatLab',
    duration: 10000,
    mediaImage: Constants.ALBUM_ART_TRACK_001,
    rawFileName: 'track_001.mp3'
  },
  {
    assetId: '002',
    title: 'Focus Mode',
    artist: 'ChillWave',
    duration: 8000,
    mediaImage: Constants.ALBUM_ART_TRACK_002,
    rawFileName: 'track_002.mp3'
  },
  {
    assetId: '003',
    title: 'Power Up',
    artist: 'EnergyKit',
    duration: 12000,
    mediaImage: Constants.ALBUM_ART_TRACK_003,
    rawFileName: 'track_003.mp3'
  }
];