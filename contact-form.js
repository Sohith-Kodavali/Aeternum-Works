/* ============================================================
   AETERNUM — SHARED CONTACT FORM (Formspree AJAX + meter + success)
   Applies to every form[data-aecf-form] on the page.
   ============================================================ */
(function () {
  var forms = document.querySelectorAll('form[data-aecf-form]');
  if (!forms.length) return;

  Array.prototype.forEach.call(forms, function (form) {
    var card = form.closest('.aecf-card') || document;
    var statusEl = card.querySelector('.aecf-statusline');
    var submitBtn = form.querySelector('.aecf-submit');
    var labelEl = submitBtn ? submitBtn.querySelector('.aecf-btn-label') : null;
    var successBox = card.querySelector('.aecf-success');
    var againBtn = card.querySelector('.aecf-again');
    var meterFill = card.querySelector('.aecf-meter-fill');
    var defaultLabel = labelEl ? labelEl.textContent : '';

    function setStatus(msg, type) {
      if (!statusEl) return;
      statusEl.textContent = msg || '';
      statusEl.className = 'aecf-statusline' + (type ? ' ' + type : '');
    }

    function updateFormState() {
      var fields = form.querySelectorAll('input, select, textarea');
      var total = 0, filled = 0;
      Array.prototype.forEach.call(fields, function (el) {
        if (el.type === 'hidden' || el.classList.contains('aecf-hp')) return;
        total++;
        var val = (el.value || '').trim();
        var wrap = el.closest('.aecf-field');
        if (wrap) wrap.classList.toggle('is-filled', !!val);
        if (el.tagName === 'SELECT') el.classList.toggle('is-empty', !val);
        if (val) filled++;
      });
      var pct = total ? Math.round((filled / total) * 100) : 0;
      if (meterFill) {
        meterFill.style.width = pct + '%';
        meterFill.classList.toggle('has-fill', pct > 0);
      }
    }

    form.addEventListener('input', updateFormState);
    form.addEventListener('change', updateFormState);

    /* ---- floating-field effects: charge glow + caret sparks ---- */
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
      s.style.setProperty('--dx', (Math.random() * 18 - 9).toFixed(1) + 'px');
      s.style.setProperty('--dy', (-22 - Math.random() * 18).toFixed(1) + 'px');
      layer.appendChild(s);
      setTimeout(function () { if (s.parentNode) s.parentNode.removeChild(s); }, 1000);
    }

    function charge(field, input) {
      var len = (input.value || '').length;
      field.style.setProperty('--charge', Math.min(1, len / 26).toFixed(2));
    }

    Array.prototype.forEach.call(form.querySelectorAll('.aecf-field'), function (field) {
      var input = field.querySelector('input, select, textarea');
      if (!input) return;
      var layer = document.createElement('span');
      layer.className = 'aecf-spark-layer';
      layer.setAttribute('aria-hidden', 'true');
      field.appendChild(layer);
      var last = (input.value || '').length;
      input.addEventListener('input', function () {
        var len = (input.value || '').length;
        if (len > last && input.tagName === 'INPUT') emitSpark(field, input);
        last = len;
        charge(field, input);
      });
      input.addEventListener('focus', function () { charge(field, input); });
      input.addEventListener('blur', function () {
        if (!(input.value || '').length) field.style.setProperty('--charge', '0');
      });
    });

    form.addEventListener('submit', function (e) {
      e.preventDefault();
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
        updateFormState();
        Array.prototype.forEach.call(form.querySelectorAll('.aecf-field'), function (f) {
          f.style.setProperty('--charge', '0');
        });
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
        updateFormState();
        setStatus('', '');
        var first = form.querySelector('input:not([type=hidden]), select, textarea');
        if (first) setTimeout(function () { first.focus(); }, 60);
      });
    }

    updateFormState();
  });
})();
