// preview.js — live Chrome Web Store listing preview

const Preview = (() => {
  // Update the preview frame with current form data
  function update(data) {
    // Name
    const nameEl = document.getElementById('preview-name');
    if (nameEl) nameEl.textContent = data.name || 'Extension Name';

    // Short description
    const shortEl = document.getElementById('preview-short');
    if (shortEl) shortEl.textContent = data.shortDesc || 'Your short description appears here.';

    // Detailed description
    const detailEl = document.getElementById('preview-detail');
    if (detailEl) {
      const desc = data.detailDesc || 'Your detailed description appears here.';
      detailEl.textContent = desc;
    }

    // Category
    const catEl = document.getElementById('preview-category');
    if (catEl) {
      catEl.textContent = data.category
        ? capitalize(data.category)
        : '—';
    }

    // Date
    const dateEl = document.getElementById('preview-date');
    if (dateEl) {
      dateEl.textContent = new Date().toLocaleDateString('en-US', {
        month: 'short',
        day: 'numeric',
        year: 'numeric',
      });
    }
  }

  // Update the icon preview in both assets and preview tabs
  function updateIcon(dataUrl) {
    const previewIcon = document.getElementById('preview-icon');
    const iconPreview = document.getElementById('icon-preview');

    if (dataUrl) {
      if (previewIcon) previewIcon.innerHTML = `<img src="${dataUrl}" alt="icon">`;
      if (iconPreview) iconPreview.innerHTML = `<img src="${dataUrl}" alt="icon">`;
    } else {
      if (previewIcon) previewIcon.innerHTML = '<span>⟐</span>';
      if (iconPreview) iconPreview.innerHTML = '<span>128×128</span>';
    }
  }

  // Update screenshots in preview tab
  function updateScreenshots(screenshots) {
    const container = document.getElementById('preview-screenshots');
    if (!container) return;

    if (screenshots.length === 0) {
      container.innerHTML = '<div class="preview-screenshot-placeholder">Screenshot preview</div>';
      return;
    }

    container.innerHTML = screenshots
      .map(
        (src) =>
          `<img src="${src}" alt="screenshot" />`
      )
      .join('');
  }

  function capitalize(str) {
    return str.charAt(0).toUpperCase() + str.slice(1);
  }

  return { update, updateIcon, updateScreenshots };
})();
