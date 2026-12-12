/* ============================================================
   AETERNUM — SHARED CONTACT FORM
   Formspree submit · custom dropdowns · progress · caret sparks
   ============================================================ */
(function () {
  var forms = document.querySelectorAll('form[data-aecf-form]');
  if (!forms.length) return;

  function forEach(list, fn) { Array.prototype.forEach.call(list, fn); }

  /* ---------- custom dropdown ---------- */
  function closeSelect(sel) {
    if (!sel) return;
    sel.classList.remove('is-open');
    var menu = sel.querySelector('.aecf-select-menu');
    var trigger = sel.querySelector('.aecf-select-trigger');
    var field = sel.closest('.aecf-field');
    if (menu) menu.hidden = true;
    if (trigger) trigger.setAttribute('aria-expanded', 'false');
    if (field) field.classList.remove('is-menu-open');
  }

  function enhanceSelect(sel, onChange) {
    var trigger = sel.querySelector('.aecf-select-trigger');
    var valueEl = sel.querySelector('.aecf-select-value');
    var menu = sel.querySelector('.aecf-select-menu');
    var input = sel.querySelector('input[type="hidden"]');
    if (!trigger || !menu || !valueEl || !input) return;
    var field = sel.closest('.aecf-field');
    var opts = Array.prototype.slice.call(menu.querySelectorAll('.aecf-option'));
    var placeholder = valueEl.textContent;

    function markActive(opt) {
      forEach(opts, function (o) { o.classList.toggle('is-active', o === opt); });
    }

    function choose(opt) {
      if (!opt) return;
      input.value = opt.getAttribute('data-value') || '';
      valueEl.textContent = opt.textContent.trim();
      sel.classList.add('has-value');
      sel.classList.remove('is-invalid');
      forEach(opts, function (o) {
        o.classList.toggle('is-selected', o === opt);
        o.setAttribute('aria-selected', o === opt ? 'true' : 'false');
      });
      if (field) field.classList.add('is-filled');
      closeSelect(sel);
      trigger.focus();
      if (onChange) onChange();
    }

    function open() {
      forEach(document.querySelectorAll('.aecf-select.is-open'), function (o) {
        if (o !== sel) closeSelect(o);
      });
      sel.classList.add('is-open');
      menu.hidden = false;
      trigger.setAttribute('aria-expanded', 'true');
      if (field) field.classList.add('is-menu-open');
      var current = menu.querySelector('.aecf-option.is-selected') || opts[0];
      markActive(current);
      if (current) current.focus();
    }

    trigger.addEventListener('click', function (e) {
      e.preventDefault();
      if (sel.classList.contains('is-open')) closeSelect(sel);
      else open();
    });

    trigger.addEventListener('keydown', function (e) {
      if (e.key === 'ArrowDown' || e.key === 'Enter' || e.key === ' ') {
        e.preventDefault();
        open();
      } else if (e.key === 'Escape') {
        closeSelect(sel);
      }
    });

    forEach(opts, function (opt) {
      opt.addEventListener('mouseenter', function () { markActive(opt); });
      opt.addEventListener('click', function (e) {
        e.preventDefault();
        choose(opt);
      });
    });

    menu.addEventListener('keydown', function (e) {
      var idx = opts.indexOf(document.activeElement);
      if (e.key === 'ArrowDown') {
        e.preventDefault();
        var next = opts[idx + 1] || opts[0];
        markActive(next); next.focus();
      } else if (e.key === 'ArrowUp') {
        e.preventDefault();
        var prev = opts[idx - 1] || opts[opts.length - 1];
        markActive(prev); prev.focus();
      } else if (e.key === 'Home') {
        e.preventDefault();
        markActive(opts[0]); opts[0].focus();
      } else if (e.key === 'End') {
        e.preventDefault();
        markActive(opts[opts.length - 1]); opts[opts.length - 1].focus();
      } else if (e.key === 'Enter' || e.key === ' ') {
        e.preventDefault();
        if (idx > -1) choose(opts[idx]);
      } else if (e.key === 'Escape' || e.key === 'Tab') {
        closeSelect(sel);
        if (e.key === 'Escape') trigger.focus();
      }
    });

    sel.__isValid = function () {
      return sel.getAttribute('data-required') !== 'true' || !!input.value;
    };
    sel.__error = function () { return sel.getAttribute('data-error') || 'Please choose an option.'; };
    sel.__reset = function () {
      input.value = '';
      valueEl.textContent = placeholder;
      sel.classList.remove('has-value', 'is-invalid', 'is-open');
      menu.hidden = true;
      trigger.setAttribute('aria-expanded', 'false');
      if (field) field.classList.remove('is-menu-open');
      forEach(opts, function (o) {
        o.classList.remove('is-selected', 'is-active');
        o.setAttribute('aria-selected', 'false');
      });
      if (field) field.classList.remove('is-filled');
    };
  }

  document.addEventListener('click', function (e) {
    forEach(document.querySelectorAll('.aecf-select.is-open'), function (sel) {
      if (!sel.contains(e.target)) closeSelect(sel);
    });
  });

  /* ---------- one form ---------- */
  forEach(forms, function (form) {
    var card = form.closest('.aecf-card') || document;
    var statusEl = card.querySelector('.aecf-statusline');
    var submitBtn = form.querySelector('.aecf-submit');
    var labelEl = submitBtn ? submitBtn.querySelector('.aecf-btn-label') : null;
    var successBox = card.querySelector('.aecf-success');
    var againBtn = card.querySelector('.aecf-again');
    var meterFill = card.querySelector('.aecf-meter-fill');
    var defaultLabel = labelEl ? labelEl.textContent : '';
    var selects = Array.prototype.slice.call(form.querySelectorAll('[data-aecf-select]'));

    function setStatus(msg, type) {
      if (!statusEl) return;
      statusEl.textContent = msg || '';
      statusEl.className = 'aecf-statusline' + (type ? ' ' + type : '');
    }

    function updateFormState() {
      var total = 0, filled = 0;
      forEach(form.querySelectorAll('input, textarea'), function (el) {
        if (el.type === 'hidden' || el.classList.contains('aecf-hp')) return;
        total++;
        var val = (el.value || '').trim();
        var wrap = el.closest('.aecf-field');
        if (wrap) wrap.classList.toggle('is-filled', !!val);
        if (val) filled++;
      });
      forEach(selects, function (sel) {
        total++;
        var input = sel.querySelector('input[type="hidden"]');
        var val = input ? (input.value || '').trim() : '';
        var wrap = sel.closest('.aecf-field');
        if (wrap) wrap.classList.toggle('is-filled', !!val);
        if (val) filled++;
      });
      var pct = total ? Math.round((filled / total) * 100) : 0;
      if (meterFill) meterFill.style.width = pct + '%';
    }

    forEach(selects, function (sel) { enhanceSelect(sel, updateFormState); });

    /* caret sparks */
    function caretX(input) {
      var cs = getComputedStyle(input);
      var mirror = document.createElement('span');
      mirror.style.cssText = 'position:absolute;left:-9999px;top:0;visibility:hidden;white-space:pre;font:' +
        cs.font + ';letter-spacing:' + cs.letterSpacing;
      mirror.textContent = (input.value || '').slice(0, input.selectionStart || 0);
      document.body.appendChild(mirror);
      var w = mirror.offsetWidth;
      document.body.removeChild(mirror);
      return w;
    }

    function emitSpark(field, input) {
      var layer = field.querySelector('.aecf-spark-layer');
      if (!layer) return;
      var fRect = field.getBoundingClientRect();
      var iRect = input.getBoundingClientRect();
      var x = iRect.left - fRect.left + caretX(input) - (input.scrollLeft || 0);
      var y = iRect.top - fRect.top + iRect.height * 0.42;
      if (x < 8 || x > fRect.width - 8) return;
      var s = document.createElement('span');
      s.className = 'aecf-typing-spark';
      s.style.left = x + 'px';
      s.style.top = y + 'px';
      s.style.setProperty('--dx', (Math.random() * 16 - 8).toFixed(1) + 'px');
      s.style.setProperty('--dy', (-20 - Math.random() * 16).toFixed(1) + 'px');
      layer.appendChild(s);
      setTimeout(function () { if (s.parentNode) s.parentNode.removeChild(s); }, 950);
    }

    forEach(form.querySelectorAll('.aecf-field'), function (field) {
      var input = field.querySelector('input:not([type="hidden"]), textarea');
      if (!input) return;
      var layer = document.createElement('span');
      layer.className = 'aecf-spark-layer';
      layer.setAttribute('aria-hidden', 'true');
      field.appendChild(layer);
      var last = (input.value || '').length;
      input.addEventListener('input', function () {
        var len = (input.value || '').length;
        if (len > last) emitSpark(field, input);
        last = len;
      });
    });

    form.addEventListener('input', updateFormState);
    form.addEventListener('change', updateFormState);

    form.addEventListener('submit', function (e) {
      e.preventDefault();

      var invalid = null;
      forEach(selects, function (sel) {
        if (!invalid && !sel.__isValid()) {
          invalid = sel;
          sel.classList.add('is-invalid');
        }
      });
      if (invalid) {
        setStatus(invalid.__error(), 'error');
        var trigger = invalid.querySelector('.aecf-select-trigger');
        if (trigger) trigger.focus();
        return;
      }

      if (submitBtn) { submitBtn.classList.add('loading'); submitBtn.disabled = true; }
      if (labelEl) labelEl.textContent = 'Sending';
      setStatus('', '');

      fetch(form.action, {
        method: 'POST',
        body: new FormData(form),
        headers: { 'Accept': 'application/json' }
      }).then(function (res) {
        if (res.ok) return res.json().catch(function () { return {}; });
        return res.json().catch(function () {
          return { error: 'Submission failed. Please try again.' };
        }).then(function (data) {
          throw new Error((data && data.error) || 'Something went wrong. Please email us at contact@aeternumworks.in.');
        });
      }).then(function () {
        form.reset();
        forEach(selects, function (sel) { sel.__reset(); });
        updateFormState();
        form.hidden = true;
        if (successBox) successBox.hidden = false;
        setStatus('', '');
      }).catch(function (err) {
        setStatus((err && err.message) || 'Something went wrong. Please try again.', 'error');
      }).finally(function () {
        if (submitBtn) { submitBtn.classList.remove('loading'); submitBtn.disabled = false; }
        if (labelEl) labelEl.textContent = defaultLabel;
      });
    });

    if (againBtn) {
      againBtn.addEventListener('click', function () {
        if (successBox) successBox.hidden = true;
        form.hidden = false;
        forEach(selects, function (sel) { sel.__reset(); });
        updateFormState();
        setStatus('', '');
        var first = form.querySelector('input:not([type="hidden"]), textarea');
        if (first) setTimeout(function () { first.focus(); }, 60);
      });
    }

    updateFormState();
  });

  /* ---------- section dots — same treatment as the other sections ---------- */
  (function () {
    var canvas = document.getElementById('contactParticles');
    if (!canvas) return;
    var section = canvas.closest('.aecf-section');
    if (!section || section.classList.contains('aecf-light')) return;
    var ctx = canvas.getContext('2d');
    if (!ctx) return;

    var color = 'oklch(78% .16 82';
    var particles = [], w = 0, h = 0, mx = 0, my = 0, rAF = null;

    function resize() {
      var rect = canvas.parentElement.getBoundingClientRect();
      w = canvas.width = rect.width;
      h = canvas.height = rect.height;
    }
    resize();
    window.addEventListener('resize', resize);

    for (var i = 0; i < 60; i++) {
      particles.push({
        x: Math.random() * w,
        y: Math.random() * h,
        vx: (Math.random() - .5) * .5,
        vy: -Math.random() * .7 - .3,
        size: Math.random() * 2.2 + .8,
        opacity: Math.random() * .35 + .12
      });
    }

    window.addEventListener('pointermove', function (e) {
      var rect = canvas.getBoundingClientRect();
      mx = e.clientX - rect.left;
      my = e.clientY - rect.top;
    });

    function animate() {
      rAF = requestAnimationFrame(animate);
      ctx.clearRect(0, 0, w, h);
      for (var i = 0; i < particles.length; i++) {
        var p = particles[i];
        var dx = mx - p.x, dy = my - p.y, dist = Math.sqrt(dx * dx + dy * dy);
        if (dist < 200) { p.vx += dx / dist * .025; p.vy += dy / dist * .025; }
        p.x += p.vx; p.y += p.vy;
        p.vx *= .99; p.vy *= .99;
        if (p.y < -20) { p.y = h + 20; p.x = Math.random() * w; }
        if (p.x < -20 || p.x > w + 20) { p.x = Math.random() * w; }
        ctx.beginPath();
        ctx.arc(p.x, p.y, p.size, 0, Math.PI * 2);
        ctx.fillStyle = color + '/' + p.opacity + ')';
        ctx.fill();
      }
    }

    if ('IntersectionObserver' in window) {
      new IntersectionObserver(function (es) {
        if (es[0].isIntersecting) { if (!rAF) animate(); }
        else if (rAF) { cancelAnimationFrame(rAF); rAF = null; }
      }, { threshold: 0 }).observe(section);
    } else {
      animate();
    }
  })();
})();
