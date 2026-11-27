(function () {
  "use strict";

  var handler = window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.perf;
  var selectors = { action: "button", binding: "input" };
  var gestureStarts = ["mousedown", "keydown", "click", "input", "change"];
  var armed = null;
  var frameInterval = null;

  function post(message) {
    if (handler) {
      handler.postMessage(message);
    }
  }

  function afterNextPaint(callback) {
    requestAnimationFrame(function () {
      var channel = new MessageChannel();
      channel.port1.onmessage = callback;
      channel.port2.postMessage(0);
    });
  }

  function sampleFrameInterval() {
    var stamps = [];
    function tick(time) {
      stamps.push(time);
      if (stamps.length < 21) {
        requestAnimationFrame(tick);
        return;
      }
      var gaps = [];
      for (var i = 1; i < stamps.length; i++) {
        gaps.push(stamps[i] - stamps[i - 1]);
      }
      gaps.sort(function (a, b) { return a - b; });
      frameInterval = gaps[Math.floor(gaps.length / 2)];
    }
    requestAnimationFrame(tick);
  }

  function control(kind, index) {
    return document.querySelectorAll(selectors[kind])[index] || null;
  }

  function monitorGaps(state) {
    var channel = new MessageChannel();
    channel.port1.onmessage = function () {
      if (!state.monitoring) {
        return;
      }
      var now = performance.now();
      state.longestGap = Math.max(state.longestGap, now - state.last);
      state.last = now;
      channel.port2.postMessage(0);
    };
    channel.port2.postMessage(0);
  }

  function onCapture(event) {
    var state = armed;
    if (!state) {
      return;
    }
    if (state.handlerStart < 0) {
      state.handlerStart = performance.now();
      state.firstStamp = event.timeStamp;
      state.last = state.handlerStart;
      state.monitoring = true;
      monitorGaps(state);
    }
    if (event.type === state.type) {
      state.seen += 1;
    }
  }

  function onBubble(event) {
    var state = armed;
    if (!state || event.type !== state.type || state.seen < state.count || state.finishing) {
      return;
    }
    state.finishing = true;
    queueMicrotask(function () {
      void document.documentElement.offsetHeight;
      state.layoutEnd = performance.now();
      afterNextPaint(function () {
        var painted = performance.now();
        state.monitoring = false;
        armed = null;
        post({
          kind: "painted",
          eventToPaint: painted - state.firstStamp,
          handlerToLayout: state.layoutEnd - state.handlerStart,
          longestGap: Math.max(state.longestGap, painted - state.last)
        });
      });
    });
  }

  gestureStarts.forEach(function (type) {
    window.addEventListener(type, onCapture, true);
    window.addEventListener(type, onBubble, false);
  });

  window.perfReady = function () {
    afterNextPaint(function () {
      var navigation = performance.getEntriesByType("navigation")[0];
      post({
        kind: "first",
        painted: performance.now(),
        domContentLoaded: navigation ? navigation.domContentLoadedEventEnd : -1
      });
      sampleFrameInterval();
    });
  };

  window.perfFrameRate = function () {
    return frameInterval;
  };

  window.perfLocate = function (kind, index) {
    var element = control(kind, index);
    if (!element) {
      return null;
    }
    var rect = element.getBoundingClientRect();
    return [rect.left, rect.top, rect.width, rect.height];
  };

  window.perfFocused = function (kind, index) {
    return document.activeElement === control(kind, index);
  };

  window.perfSelectAll = function () {
    var element = document.activeElement;
    if (element && element.select) {
      element.select();
    }
    return true;
  };

  window.perfBlur = function () {
    var element = document.activeElement;
    if (element && element.blur) {
      element.blur();
    }
    return true;
  };

  window.perfArm = function (type, count) {
    armed = { type: type, count: count, seen: 0, firstStamp: -1, handlerStart: -1, layoutEnd: -1, longestGap: 0, last: 0, monitoring: false, finishing: false };
    return true;
  };
})();
