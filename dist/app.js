// Valoric frontend — the generate client. Plain JS, no framework.
// The product is one form and one button; a framework would be ceremony.

(function() {
  var f = document.getElementById('f');
  var q = document.getElementById('q');
  var g = document.getElementById('g');
  var m = document.getElementById('m');
  var k = document.getElementById('k');

  // Example pills
  document.querySelectorAll('.examples a').forEach(function(a) {
    a.addEventListener('click', function(e) {
      e.preventDefault();
      q.value = a.getAttribute('data-prompt');
      q.focus();
    });
  });

  f.addEventListener('submit', function(e) {
    e.preventDefault();
    var prompt = q.value.trim();
    if (!prompt) {
      showError('Describe your business');
      return;
    }

    // Build body
    var body = {prompt: prompt};
    var key = k ? k.value.trim() : '';
    if (key) body.key = key;

    // Also try template first — if the server has it, free tier
    // The server tries template path first, so this is free
    generate(body);
  });

  function generate(body) {
    g.disabled = true;
    g.textContent = 'Generating…';
    m.className = 'm';
    document.body.classList.add('generating');

    fetch('/api/generate', {
      method: 'POST',
      headers: {'Content-Type': 'application/json'},
      body: JSON.stringify(body)
    })
    .then(function(r) { return r.json().then(function(d) {return {status: r.status, body: d};}); })
    .then(function(res) {
      document.body.classList.remove('generating');
      if (res.body && res.body.ok) {
        window.location.href = '/c/' + res.body.creation;
      } else {
        g.disabled = false;
        g.textContent = 'Generate';
        showError(res.body && res.body.msg ? res.body.msg : 'Generation failed');
      }
    })
    .catch(function() {
      document.body.classList.remove('generating');
      g.disabled = false;
      g.textContent = 'Generate';
      showError('Network error');
    });
  }

  function showError(msg) {
    m.textContent = msg;
    m.className = 'm show';
  }
})();
