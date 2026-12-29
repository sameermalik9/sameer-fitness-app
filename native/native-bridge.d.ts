/** Type declarations for native-bridge.js (optional; for editors/TS). */
export interface NativeResult {
  native: boolean;
  available: boolean;
  [key: string]: unknown;
}

export interface RestTimerOptions {
  seconds?: number;
  workoutName?: string;
  exerciseName?: string;
  setLabel?: string;
}

export interface SameerNative {
  isNative(): boolean;
  platform(): string;
  startRest(opts: RestTimerOptions): Promise<NativeResult>;
  pauseRest(): Promise<NativeResult>;
  resumeRest(): Promise<NativeResult>;
  togglePauseRest(): Promise<NativeResult>;
  addRestTime(seconds: number): Promise<NativeResult>;
  endRest(): Promise<NativeResult>;
  restTimerStatus(): Promise<NativeResult>;
  healthRequestAuthorization(): Promise<NativeResult>;
  healthSaveWorkout(opts: {
    startISO: string;
    endISO: string;
    activity?: string;
    distanceKm?: number;
    activeEnergyKcal?: number;
  }): Promise<NativeResult>;
  healthSaveWeightLb(pounds: number, dateISO?: string): Promise<NativeResult>;
  healthLatestWeight(): Promise<NativeResult>;
  healthRecentWorkouts(days?: number): Promise<NativeResult>;
  cloudStatus(): Promise<NativeResult>;
  cloudSaveBackup(payload: string, force?: boolean): Promise<NativeResult>;
  cloudLoadBackup(): Promise<NativeResult>;
  storeProducts(): Promise<NativeResult>;
  storePurchase(productId: string): Promise<NativeResult>;
  storeRestore(): Promise<NativeResult>;
  storeEntitlements(): Promise<NativeResult>;
  watchSendState(state: Record<string, unknown>): Promise<NativeResult>;
  watchStatus(): Promise<NativeResult>;
  updateWidgetData(data: {
    weeklyMinutes?: number;
    weeklyGoalMinutes?: number;
    streakDays?: number;
    nextWorkout?: string;
  }): Promise<NativeResult>;
  onEvent(fn: (event: Record<string, unknown>) => void): () => void;
}

declare global {
  interface Window {
    SameerNative: SameerNative;
  }
}
