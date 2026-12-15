/* Public application IDs are supplied by build_y8.py. */
(() => {
  const config = window.SIXFOLD_Y8_CONFIG;
  const state = window.sixfoldY8 = {
    status: 'loading', sdk: null, adsReady: false,
    pending: false, adActive: false, lastBreak: null
  };
  const notify = (event) => window.sixfoldPlatform?.callback?.(event);
  // Deploy's asynchronous pointer-lock request can complete after beforeAd.
  // Release that late lock as well, so the player can operate the ad UI.
  document.addEventListener('pointerlockchange', () => {
    if (state.adActive && document.pointerLockElement) document.exitPointerLock();
  });
  const finishAd = () => {
    if (state.adActive) {
      state.adActive = false;
      notify('ad_finished');
    }
  };
  state.requestInterstitial = (placement) => {
    if (!state.sdk || state.status !== 'initialized' || state.pending || state.adActive ||
        !config.ads || !['start', 'next'].includes(placement)) return;
    state.pending = true;
    try {
      Promise.resolve(state.sdk.showAd({
        type: placement,
        name: placement === 'start' ? 'deploy-run' : 'respawn',
        beforeAd: () => {
          if (state.adActive) return;
          state.adActive = true;
          notify('ad_started');
          if (document.pointerLockElement) document.exitPointerLock();
        },
        afterAd: finishAd,
        adBreakDone: (info) => {
          state.lastBreak = info?.breakStatus || 'unknown';
          finishAd();
          state.pending = false;
        }
      })).catch(() => {
        state.lastBreak = 'error';
        finishAd();
      }).finally(() => { state.pending = false; });
    } catch (error) {
      state.lastBreak = 'error';
      finishAd();
      state.pending = false;
    }
  };
  const initialize = () => {
    if (state.sdk) return;
    try {
      const sdk = state.sdk = window.y8.sdk();
      sdk.onAuth((_user, error) => {
        if (error) console.warn('Y8 sign-in unavailable; guest play remains available.');
      });
      // This release has no account features: everyone plays as a guest.
      const result = sdk.init({ appId: config.appId, autoLogin: false }, {
        gameId: config.gameId,
        preloadAdBreaks: 'on',
        sound: 'on',
        onReady: () => { state.adsReady = true; }
      });
      state.status = 'initialized';
      if (result && typeof result.catch === 'function') {
        result.catch(() => { state.status = 'unavailable'; });
      }
    } catch (error) {
      state.status = 'unavailable';
      console.warn('Y8 SDK unavailable; guest play remains available.');
    }
  };
  window.addEventListener('y8sdk.ready', initialize, { once: true });
  if (window.y8 && window.y8.emitReadyEvent) window.y8.emitReadyEvent();
  window.setTimeout(() => {
    if (state.status === 'loading') state.status = 'unavailable';
  }, 15000);
})();
