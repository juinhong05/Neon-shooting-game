/* Keep startup visible until Godot has actually rendered its first frame. */
(() => {
  const overlay = document.getElementById('loading');
  const message = document.getElementById('message');
  const progress = document.getElementById('progress');
  const errorText = document.getElementById('error');
  const retry = document.getElementById('retry');
  let failed = false;
  let engine;
  const fail = (reason) => {
    if (failed) return;
    failed = true;
    overlay.hidden = false;
    message.textContent = 'Sixfold could not start.';
    progress.hidden = true;
    errorText.hidden = false;
    errorText.textContent = String(reason?.message || reason);
    retry.hidden = false;
  };
  retry.addEventListener('click', () => window.location.reload());
  window.addEventListener('sixfold.ready', () => {
    if (!failed) overlay.hidden = true;
  }, { once: true });
  document.getElementById('canvas').addEventListener('webglcontextlost', (event) => {
    event.preventDefault();
    fail('The graphics connection was lost. Close other demanding tabs and retry.');
  });
  const start = () => {
    if (engine || failed) return;
    try {
      const missing = Engine.getMissingFeatures({ threads: false });
      if (missing.length) {
        fail('This game requires WebGL 2 and WebAssembly. Enable browser graphics acceleration or try an up-to-date desktop browser.\n' + missing.join('\n'));
        return;
      }
      engine = new Engine({
        ...window.SIXFOLD_ENGINE_CONFIG,
        ensureCrossOriginIsolationHeaders: false,
        onExit: (code) => fail('The game stopped during startup or play (code ' + code + '). Please retry.'),
        onPrintError: (...args) => {
          console.error(...args);
          const text = args.join(' ');
          if (/Corrupted header|Couldn.t load project|Couldn.t load file.*project.binary|SCRIPT ERROR|Parse Error|out of memory/i.test(text)) fail(text);
        }
      });
      engine.startGame({
        onProgress: (current, total) => {
          if (total > 0) {
            progress.max = total; progress.value = current;
            message.textContent = current < total
              ? 'Downloading the city… ' + Math.round(current / total * 100) + '%'
              : 'Preparing graphics… the first launch can take a little longer.';
          }
        }
      }).then(() => {
        if (!failed && !window.sixfoldGameReady) {
          message.textContent = 'Preparing graphics… the first launch can take a little longer.';
          progress.removeAttribute('value');
        }
      }).catch(fail);
    } catch (error) { fail(error); }
  };
  window.sixfoldLoading = { start, fail };
})();
