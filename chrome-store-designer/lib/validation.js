// validation.js — Chrome Web Store constraint validation

const Validation = (() => {
  // Chrome Web Store hard constraints
  const CONSTRAINTS = {
    name: { max: 45, required: true },
    shortDesc: { max: 132, required: true },
    singlePurpose: { max: 132, required: true },
    detailDesc: { max: 13000, required: true },
    screenshots: { min: 1, max: 5 },
  };

  // Validate a single field
  // Returns { valid: bool, message: string, remaining: number }
  function validateField(name, value) {
    const rule = CONSTRAINTS[name];
    if (!rule) return { valid: true, message: '', remaining: 0 };

    const len = value.length;

    if (rule.required && len === 0) {
      return { valid: false, message: 'Required field', remaining: 0 };
    }

    if (rule.max && len > rule.max) {
      return {
        valid: false,
        message: `Max ${rule.max} characters`,
        remaining: rule.max - len,
      };
    }

    return {
      valid: true,
      message: '',
      remaining: rule.max ? rule.max - len : Infinity,
    };
  }

  // Validate the entire listing
  // Returns { valid: bool, errors: { field: message } }
  function validateListing(data) {
    const errors = {};

    for (const [field, rule] of Object.entries(CONSTRAINTS)) {
      const value = data[field] || '';
      const result = validateField(field, value);
      if (!result.valid) {
        errors[field] = result.message;
      }
    }

    return {
      valid: Object.keys(errors).length === 0,
      errors,
    };
  }

  // Update a counter element with remaining chars
  function updateCounter(inputEl, counterEl, max) {
    const remaining = max - inputEl.value.length;
    counterEl.textContent = inputEl.value.length;
    counterEl.parentElement.classList.toggle('warning', remaining < 0);
  }

  return {
    CONSTRAINTS,
    validateField,
    validateListing,
    updateCounter,
  };
})();
