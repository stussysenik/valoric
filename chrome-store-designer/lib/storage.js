// storage.js — Chrome extension storage persistence

const Storage = (() => {
  const STORAGE_KEY = 'chrome-store-designer-listing';

  // Save listing data to chrome.storage.local
  // Falls back to localStorage if chrome.storage is unavailable
  async function save(data) {
    try {
      if (typeof chrome !== 'undefined' && chrome.storage && chrome.storage.local) {
        await chrome.storage.local.set({ [STORAGE_KEY]: data });
      } else {
        localStorage.setItem(STORAGE_KEY, JSON.stringify(data));
      }
      return true;
    } catch (e) {
      console.error('Storage save failed:', e);
      return false;
    }
  }

  // Load listing data from storage
  async function load() {
    try {
      if (typeof chrome !== 'undefined' && chrome.storage && chrome.storage.local) {
        const result = await chrome.storage.local.get(STORAGE_KEY);
        return result[STORAGE_KEY] || null;
      } else {
        const raw = localStorage.getItem(STORAGE_KEY);
        return raw ? JSON.parse(raw) : null;
      }
    } catch (e) {
      console.error('Storage load failed:', e);
      return null;
    }
  }

  // Clear stored data
  async function clear() {
    try {
      if (typeof chrome !== 'undefined' && chrome.storage && chrome.storage.local) {
        await chrome.storage.local.remove(STORAGE_KEY);
      } else {
        localStorage.removeItem(STORAGE_KEY);
      }
      return true;
    } catch (e) {
      console.error('Storage clear failed:', e);
      return false;
    }
  }

  // Export data as a downloadable JSON file
  function exportJSON(data) {
    const json = JSON.stringify(data, null, 2);
    const blob = new Blob([json], { type: 'application/json' });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = `chrome-store-listing-${Date.now()}.json`;
    document.body.appendChild(a);
    a.click();
    document.body.removeChild(a);
    URL.revokeObjectURL(url);
  }

  return { save, load, clear, exportJSON };
})();
