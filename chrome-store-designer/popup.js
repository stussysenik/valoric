// popup.js — main popup orchestrator

(() => {
  // Form field references
  const fields = {
    name: document.getElementById('ext-name'),
    shortDesc: document.getElementById('short-desc'),
    detailDesc: document.getElementById('detail-desc'),
    singlePurpose: document.getElementById('single-purpose'),
    category: document.getElementById('category'),
    website: document.getElementById('website'),
    privacyUrl: document.getElementById('privacy-url'),
  };

  // Counter elements
  const counters = {
    name: document.getElementById('name-count'),
    shortDesc: document.getElementById('short-count'),
    singlePurpose: document.getElementById('purpose-count'),
  };

  // Status elements
  const statusText = document.getElementById('status-text');
  const validationStatus = document.getElementById('validation-status');

  // Screenshots state
  let screenshots = [];
  let iconDataUrl = null;

  // ─── Tabs ──────────────────────────────────────────────
  function initTabs() {
    const tabs = document.querySelectorAll('.tab');
    const contents = document.querySelectorAll('.tab-content');

    tabs.forEach((tab) => {
      tab.addEventListener('click', () => {
        tabs.forEach((t) => t.classList.remove('active'));
        contents.forEach((c) => c.classList.remove('active'));
        tab.classList.add('active');
        document.getElementById(tab.dataset.tab).classList.add('active');
      });
    });
  }

  // ─── Form Binding ──────────────────────────────────────
  function initForm() {
    // Char counters
    fields.name.addEventListener('input', () => {
      Validation.updateCounter(fields.name, counters.name, 45);
      updatePreview();
    });

    fields.shortDesc.addEventListener('input', () => {
      Validation.updateCounter(fields.shortDesc, counters.shortDesc, 132);
      updatePreview();
    });

    fields.singlePurpose.addEventListener('input', () => {
      Validation.updateCounter(fields.singlePurpose, counters.singlePurpose, 132);
    });

    // Other fields → preview
    fields.detailDesc.addEventListener('input', updatePreview);
    fields.category.addEventListener('change', updatePreview);

    // Radio buttons
    document.querySelectorAll('input[name="data-collection"]').forEach((radio) => {
      radio.addEventListener('change', () => saveData());
    });
  }

  // ─── Preview ───────────────────────────────────────────
  function updatePreview() {
    const data = {
      name: fields.name.value,
      shortDesc: fields.shortDesc.value,
      detailDesc: fields.detailDesc.value,
      category: fields.category.value,
    };
    Preview.update(data);
    Preview.updateIcon(iconDataUrl);
    Preview.updateScreenshots(screenshots);
    validate();
    saveData();
  }

  // ─── Validation ────────────────────────────────────────
  function validate() {
    const data = {
      name: fields.name.value,
      shortDesc: fields.shortDesc.value,
      detailDesc: fields.detailDesc.value,
      singlePurpose: fields.singlePurpose.value,
    };

    const result = Validation.validateListing(data);

    if (result.valid) {
      validationStatus.textContent = '✓ Valid';
      validationStatus.className = 'validation-ok';
      statusText.textContent = 'Ready';
    } else {
      const errorCount = Object.keys(result.errors).length;
      validationStatus.textContent = `✗ ${errorCount} issue${errorCount > 1 ? 's' : ''}`;
      validationStatus.className = 'validation-error';
      statusText.textContent = Object.values(result.errors)[0];
    }

    return result.valid;
  }

  // ─── Screenshots ───────────────────────────────────────
  function initScreenshots() {
    const addBtn = document.getElementById('add-screenshot-btn');
    const grid = document.getElementById('screenshot-grid');

    addBtn.addEventListener('click', () => {
      if (screenshots.length >= 5) {
        statusText.textContent = 'Max 5 screenshots';
        return;
      }

      const input = document.createElement('input');
      input.type = 'file';
      input.accept = 'image/png,image/jpeg';
      input.style.display = 'none';
      input.addEventListener('change', (e) => {
        const file = e.target.files[0];
        if (file) {
          const reader = new FileReader();
          reader.onload = (ev) => {
            screenshots.push(ev.target.result);
            renderScreenshots();
            updatePreview();
          };
          reader.readAsDataURL(file);
        }
        input.remove();
      });
      document.body.appendChild(input);
      input.click();
    });
  }

  function renderScreenshots() {
    const grid = document.getElementById('screenshot-grid');
    grid.innerHTML = screenshots
      .map(
        (src, i) => `
      <div class="screenshot-item">
        <img src="${src}" alt="screenshot ${i + 1}" />
        <button class="remove-btn" data-index="${i}">×</button>
      </div>
    `
      )
      .join('');

    // Remove buttons
    grid.querySelectorAll('.remove-btn').forEach((btn) => {
      btn.addEventListener('click', () => {
        const idx = parseInt(btn.dataset.index);
        screenshots.splice(idx, 1);
        renderScreenshots();
        updatePreview();
      });
    });
  }

  // ─── Icon Upload ───────────────────────────────────────
  function initIconUpload() {
    const iconBtn = document.getElementById('icon-btn');
    const iconInput = document.getElementById('icon-input');

    iconBtn.addEventListener('click', () => iconInput.click());

    iconInput.addEventListener('change', (e) => {
      const file = e.target.files[0];
      if (file) {
        const reader = new FileReader();
        reader.onload = (ev) => {
          iconDataUrl = ev.target.result;
          updatePreview();
          saveData();
        };
        reader.readAsDataURL(file);
      }
    });
  }

  // ─── Save / Load ───────────────────────────────────────
  function saveData() {
    const data = {
      name: fields.name.value,
      shortDesc: fields.shortDesc.value,
      detailDesc: fields.detailDesc.value,
      singlePurpose: fields.singlePurpose.value,
      category: fields.category.value,
      website: fields.website.value,
      privacyUrl: fields.privacyUrl.value,
      dataCollection: document.querySelector(
        'input[name="data-collection"]:checked'
      )?.value,
      screenshots,
      iconDataUrl,
    };
    Storage.save(data);
  }

  async function loadData() {
    const data = await Storage.load();
    if (!data) return;

    if (data.name) fields.name.value = data.name;
    if (data.shortDesc) fields.shortDesc.value = data.shortDesc;
    if (data.detailDesc) fields.detailDesc.value = data.detailDesc;
    if (data.singlePurpose) fields.singlePurpose.value = data.singlePurpose;
    if (data.category) fields.category.value = data.category;
    if (data.website) fields.website.value = data.website;
    if (data.privacyUrl) fields.privacyUrl.value = data.privacyUrl;
    if (data.dataCollection) {
      const radio = document.querySelector(
        `input[name="data-collection"][value="${data.dataCollection}"]`
      );
      if (radio) radio.checked = true;
    }

    if (data.screenshots) {
      screenshots = data.screenshots;
      renderScreenshots();
    }
    if (data.iconDataUrl) {
      iconDataUrl = data.iconDataUrl;
    }

    // Update counters
    counters.name.textContent = fields.name.value.length;
    counters.shortDesc.textContent = fields.shortDesc.value.length;
    counters.singlePurpose.textContent = fields.singlePurpose.value.length;

    updatePreview();
  }

  // ─── Export ────────────────────────────────────────────
  function initExport() {
    const exportBtn = document.getElementById('export-btn');
    exportBtn.addEventListener('click', () => {
      const data = {
        name: fields.name.value,
        shortDesc: fields.shortDesc.value,
        detailDesc: fields.detailDesc.value,
        singlePurpose: fields.singlePurpose.value,
        category: fields.category.value,
        website: fields.website.value,
        privacyUrl: fields.privacyUrl.value,
        dataCollection: document.querySelector(
          'input[name="data-collection"]:checked'
        )?.value,
        screenshots: screenshots.map((_, i) => `screenshot-${i + 1}.png`),
        icon: iconDataUrl ? 'icon.png' : null,
        exportedAt: new Date().toISOString(),
      };
      Storage.exportJSON(data);
      statusText.textContent = 'Exported!';
      setTimeout(() => (statusText.textContent = 'Ready'), 2000);
    });
  }

  // ─── Init ──────────────────────────────────────────────
  function init() {
    initTabs();
    initForm();
    initScreenshots();
    initIconUpload();
    initExport();
    loadData();
  }

  document.addEventListener('DOMContentLoaded', init);
})();
