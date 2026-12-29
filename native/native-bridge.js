/*
 * native-bridge.js — JS side of the native shell.
 *
 * Load this BEFORE the app script (classic script tag, no bundler needed):
 *   <script src="native-bridge.js"></script>
 * It exposes window.SameerNative. On the plain web/PWA every call is a
 * safe no-op that resolves with { native: false }, so the same index.html
 * keeps working unchanged in Safari and inside the Capacitor app.
 *
 * NOTE: index.html is intentionally NOT edited by the skeleton. Wiring
 * (e.g. calling SameerNative.startRest(...) from startRest()) is a later,
 * deliberate step — see native/README.md "Wiring the web app".
 */
(function (global) {
  'use strict';

  function plugin(name) {
    var cap = global.Capacitor;
    if (!cap || typeof cap.isNativePlatform !== 'function' || !cap.isNativePlatform()) {
      return null;
    }
    return (cap.Plugins && cap.Plugins[name]) || null;
  }

  function call(pluginName, method, args) {
    var p = plugin(pluginName);
    if (!p || typeof p[method] !== 'function') {
      return Promise.resolve({ native: false, available: false });
    }
    return p[method](args || {}).then(function (result) {
      var out = result || {};
      out.native = true;
      out.available = true;
      return out;
    });
  }

  var listeners = [];
  function emitLocal(event) {
    listeners.forEach(function (fn) {
      try { fn(event); } catch (e) { /* listener errors must not break logging */ }
    });
    if (typeof global.dispatchEvent === 'function' && typeof CustomEvent === 'function') {
      global.dispatchEvent(new CustomEvent('sameer-native', { detail: event }));
    }
  }

  var api = {
    /** True only inside the Capacitor iOS/Android shell. */
    isNative: function () {
      var cap = global.Capacitor;
      return !!(cap && typeof cap.isNativePlatform === 'function' && cap.isNativePlatform());
    },

    platform: function () {
      var cap = global.Capacitor;
      return cap && typeof cap.getPlatform === 'function' ? cap.getPlatform() : 'web';
    },

    /* ---- Rest timer Live Activity (Dynamic Island / Lock Screen) ---- */
    // opts: { seconds, workoutName, exerciseName, setLabel }
    startRest: function (opts) { return call('RestTimer', 'start', opts); },
    pauseRest: function () { return call('RestTimer', 'pause'); },
    resumeRest: function () { return call('RestTimer', 'resume'); },
    togglePauseRest: function () { return call('RestTimer', 'togglePause'); },
    addRestTime: function (seconds) { return call('RestTimer', 'addTime', { seconds: seconds }); },
    endRest: function () { return call('RestTimer', 'end'); },
    restTimerStatus: function () { return call('RestTimer', 'status'); },

    /* ---- HealthKit ---- */
    healthRequestAuthorization: function () { return call('FitnessNative', 'healthRequestAuthorization'); },
    // opts: { startISO, endISO, activity: 'strength'|'walk'|'run'|'cycle'|'swim'|'other',
    //         distanceKm?, activeEnergyKcal? }
    healthSaveWorkout: function (opts) { return call('FitnessNative', 'healthSaveWorkout', opts); },
    healthSaveWeightLb: function (pounds, dateISO) {
      return call('FitnessNative', 'healthSaveWeight', { pounds: pounds, dateISO: dateISO || null });
    },
    healthLatestWeight: function () { return call('FitnessNative', 'healthLatestWeight'); },
    healthRecentWorkouts: function (days) {
      return call('FitnessNative', 'healthRecentWorkouts', { days: days || 7 });
    },

    /* ---- iCloud / CloudKit backup sync (payload = export JSON string) ---- */
    cloudStatus: function () { return call('FitnessNative', 'cloudStatus'); },
    cloudSaveBackup: function (payload, force) {
      return call('FitnessNative', 'cloudSaveBackup', { payload: payload, force: !!force });
    },
    cloudLoadBackup: function () { return call('FitnessNative', 'cloudLoadBackup'); },

    /* ---- StoreKit 2 ---- */
    storeProducts: function () { return call('FitnessNative', 'storeProducts'); },
    storePurchase: function (productId) {
      return call('FitnessNative', 'storePurchase', { productId: productId });
    },
    storeRestore: function () { return call('FitnessNative', 'storeRestore'); },
    storeEntitlements: function () { return call('FitnessNative', 'storeEntitlements'); },

    /* ---- Apple Watch ---- */
    // state: { workoutName, exerciseName, setLabel, setsDone, setsTotal,
    //          restEndsAtEpochMs?, weeklyMinutes? }
    watchSendState: function (state) { return call('FitnessNative', 'watchSendState', state); },
    watchStatus: function () { return call('FitnessNative', 'watchStatus'); },

    /* ---- Home/Lock Screen widget data (App Group) ---- */
    // data: { weeklyMinutes, weeklyGoalMinutes, streakDays, nextWorkout }
    updateWidgetData: function (data) { return call('FitnessNative', 'updateWidgetData', data); },

    /**
     * Subscribe to native events:
     *   { type: 'restTimerStateChanged', ... }
     *   { type: 'watchEvent', event: 'setDone'|'addRestTime'|'endRest', ... }
     * Returns an unsubscribe function.
     */
    onEvent: function (fn) {
      listeners.push(fn);
      var handles = [];
      ['RestTimer', 'FitnessNative'].forEach(function (name) {
        var p = plugin(name);
        if (p && typeof p.addListener === 'function') {
          var eventName = name === 'RestTimer' ? 'restTimerStateChanged' : 'watchEvent';
          var handlePromise = p.addListener(eventName, function (data) {
            var event = data || {};
            event.type = eventName;
            fn(event);
          });
          handles.push(handlePromise);
        }
      });
      return function unsubscribe() {
        listeners = listeners.filter(function (f) { return f !== fn; });
        handles.forEach(function (h) {
          if (h && typeof h.then === 'function') {
            h.then(function (handle) { if (handle && handle.remove) handle.remove(); });
          }
        });
      };
    },

    _emitLocalForTests: emitLocal,
  };

  global.SameerNative = api;
  if (typeof module !== 'undefined' && module.exports) module.exports = api;
})(typeof window !== 'undefined' ? window : globalThis);
