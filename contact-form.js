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
        if (val) filled++;
      });
      if (meterFill) meterFill.style.width = (total ? Math.round((filled / total) * 100) : 0) + '%';
    }

    form.addEventListener('input', updateFormState);
    form.addEventListener('change', updateFormState);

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
