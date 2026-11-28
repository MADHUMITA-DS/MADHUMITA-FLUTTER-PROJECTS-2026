/* ============================================
   EMERGENCY HELP APP — Complete JavaScript
   ============================================ */

(function () {
  'use strict';

  /* ==========================================
     UTILITY FUNCTIONS
     ========================================== */

  function $(selector, parent) {
    return (parent || document).querySelector(selector);
  }

  function $$(selector, parent) {
    return Array.from((parent || document).querySelectorAll(selector));
  }

  function detectPage() {
    const path = window.location.pathname.toLowerCase();
    if (path.includes('register')) return 'register';
    if (path.includes('dashboard')) return 'dashboard';
    return 'login';
  }

  /* ==========================================
     LOCAL STORAGE HELPERS
     ========================================== */

  const Store = {
    get(key, fallback) {
      try {
        const val = localStorage.getItem('ehr_' + key);
        return val ? JSON.parse(val) : fallback;
      } catch {
        return fallback;
      }
    },
    set(key, value) {
      localStorage.setItem('ehr_' + key, JSON.stringify(value));
    },
    remove(key) {
      localStorage.removeItem('ehr_' + key);
    }
  };

  /* ==========================================
     TOAST NOTIFICATION SYSTEM
     ========================================== */

  function showToast(message, type, title) {
    type = type || 'info';
    const container = $('.toast-container') || createToastContainer();

    const iconMap = {
      success: 'bi-check-lg',
      error: 'bi-x-lg',
      warning: 'bi-exclamation-triangle',
      info: 'bi-info-lg'
    };

    const titleMap = {
      success: title || 'Success',
      error: title || 'Error',
      warning: title || 'Warning',
      info: title || 'Info'
    };

    const toast = document.createElement('div');
    toast.className = 'toast ' + type;
    toast.innerHTML =
      '<div class="toast-icon"><i class="bi ' + iconMap[type] + '"></i></div>' +
      '<div class="toast-body"><h6>' + titleMap[type] + '</h6><p>' + message + '</p></div>' +
      '<button class="toast-close" aria-label="Close"><i class="bi bi-x"></i></button>' +
      '<div class="toast-progress"></div>';

    container.appendChild(toast);

    toast.querySelector('.toast-close').addEventListener('click', function () {
      removeToast(toast);
    });

    setTimeout(function () {
      removeToast(toast);
    }, 4200);
  }

  function removeToast(toast) {
    if (!toast || !toast.parentNode) return;
    toast.classList.add('removing');
    setTimeout(function () {
      if (toast.parentNode) toast.parentNode.removeChild(toast);
    }, 300);
  }

  function createToastContainer() {
    var container = document.createElement('div');
    container.className = 'toast-container';
    document.body.appendChild(container);
    return container;
  }

  /* ==========================================
     MODAL SYSTEM
     ========================================== */

  function openModal(id) {
    var modal = document.getElementById(id);
    if (modal) {
      modal.classList.add('active');
      document.body.style.overflow = 'hidden';
    }
  }

  function closeModal(id) {
    var modal = document.getElementById(id);
    if (modal) {
      modal.classList.remove('active');
      document.body.style.overflow = '';
    }
  }

  function closeAllModals() {
    $$('.modal-overlay.active').forEach(function (m) {
      m.classList.remove('active');
    });
    document.body.style.overflow = '';
  }

  /* ==========================================
     AUTHENTICATION MODULE
     ========================================== */

  const Auth = {
    registerUser: function (data) {
      var users = Store.get('users', []);
      var exists = users.some(function (u) {
        return u.email.toLowerCase() === data.email.toLowerCase() || u.username.toLowerCase() === data.username.toLowerCase();
      });
      if (exists) return { success: false, message: 'An account with this email or username already exists.' };

      data.id = Date.now();
      data.createdAt = new Date().toISOString();
      users.push(data);
      Store.set('users', users);

      if (data.emergencyContactName && data.emergencyContactPhone) {
        var contacts = Store.get('contacts', []);
        contacts.push({
          id: Date.now() + 1,
          name: data.emergencyContactName,
          phone: data.emergencyContactPhone,
          relationship: 'Emergency Contact'
        });
        Store.set('contacts', contacts);
      }

      return { success: true, message: 'Account created successfully!' };
    },

    loginUser: function (emailOrUsername, password) {
      var users = Store.get('users', []);
      var user = users.find(function (u) {
        return (u.email.toLowerCase() === emailOrUsername.toLowerCase() || u.username.toLowerCase() === emailOrUsername.toLowerCase()) && u.password === password;
      });
      if (!user) return { success: false, message: 'Invalid credentials. Please check your email/username and password.' };

      Store.set('currentUser', {
        id: user.id,
        fullName: user.fullName,
        email: user.email,
        username: user.username,
        phone: user.phone
      });

      return { success: true, message: 'Login successful!' };
    },

    logout: function () {
      Store.remove('currentUser');
      window.location.href = 'login.html';
    },

    getCurrentUser: function () {
      return Store.get('currentUser', null);
    },

    isLoggedIn: function () {
      return !!Store.get('currentUser', null);
    }
  };

  /* ==========================================
     FORM VALIDATION
     ========================================== */

  function validateEmail(email) {
    return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email);
  }

  function validatePhone(phone) {
    var cleaned = phone.replace(/[\s\-\(\)\+]/g, '');
    return /^\d{7,15}$/.test(cleaned);
  }

  function showError(inputEl, msgEl, message) {
    if (inputEl) inputEl.classList.add('error');
    if (inputEl) inputEl.classList.remove('success');
    if (msgEl) {
      msgEl.textContent = message;
      msgEl.classList.add('visible');
    }
  }

  function clearError(inputEl, msgEl) {
    if (inputEl) inputEl.classList.remove('error');
    if (msgEl) {
      msgEl.textContent = '';
      msgEl.classList.remove('visible');
    }
  }

  function markSuccess(inputEl) {
    if (inputEl) {
      inputEl.classList.remove('error');
      inputEl.classList.add('success');
    }
  }

  /* ==========================================
     PASSWORD STRENGTH
     ========================================== */

  function getPasswordStrength(password) {
    var score = 0;
    if (password.length >= 8) score++;
    if (password.length >= 12) score++;
    if (/[A-Z]/.test(password) && /[a-z]/.test(password)) score++;
    if (/\d/.test(password)) score++;
    if (/[^A-Za-z0-9]/.test(password)) score++;

    if (score <= 1) return { level: 'weak', text: 'Weak', score: 1 };
    if (score === 2) return { level: 'fair', text: 'Fair', score: 2 };
    if (score === 3 || score === 4) return { level: 'good', text: 'Good', score: 3 };
    return { level: 'strong', text: 'Strong', score: 4 };
  }

  function updateStrengthMeter(password) {
    var meter = $('.strength-meter');
    var text = $('.strength-text');
    if (!meter || !text) return;

    if (!password) {
      meter.className = 'strength-meter';
      text.textContent = '';
      return;
    }

    var strength = getPasswordStrength(password);
    meter.className = 'strength-meter ' + strength.level;
    text.textContent = 'Password strength: ' + strength.text;
  }

  /* ==========================================
     PASSWORD TOGGLE
     ========================================== */

  function togglePassword(inputId, btn) {
    var input = document.getElementById(inputId);
    if (!input) return;
    var isPassword = input.type === 'password';
    input.type = isPassword ? 'text' : 'password';
    var icon = btn.querySelector('i');
    if (icon) {
      icon.className = isPassword ? 'bi bi-eye-slash' : 'bi bi-eye';
    }
  }

  /* ==========================================
     HAMBURGER MENU
     ========================================== */

  function toggleMobileMenu() {
    var hamburger = $('.hamburger');
    var nav = $('.navbar-nav');
    var overlay = $('.mobile-overlay');

    if (hamburger) hamburger.classList.toggle('active');
    if (nav) nav.classList.toggle('active');
    if (overlay) overlay.classList.toggle('active');

    if (nav && nav.classList.contains('active')) {
      document.body.style.overflow = 'hidden';
    } else {
      document.body.style.overflow = '';
    }
  }

  /* ==========================================
     ACTIVITY LOG
     ========================================== */

  function addActivity(action, detail) {
    var activities = Store.get('activities', []);
    activities.unshift({
      action: action,
      detail: detail || '',
      time: new Date().toISOString()
    });
    if (activities.length > 20) activities = activities.slice(0, 20);
    Store.set('activities', activities);
  }

  function formatTimeAgo(isoString) {
    var now = new Date();
    var then = new Date(isoString);
    var diffMs = now - then;
    var diffMin = Math.floor(diffMs / 60000);
    var diffHr = Math.floor(diffMs / 3600000);
    var diffDay = Math.floor(diffMs / 86400000);

    if (diffMin < 1) return 'Just now';
    if (diffMin < 60) return diffMin + 'm ago';
    if (diffHr < 24) return diffHr + 'h ago';
    if (diffDay === 1) return 'Yesterday';
    if (diffDay < 7) return diffDay + ' days ago';
    return then.toLocaleDateString();
  }

  /* ==========================================
     CONTACTS MANAGEMENT
     ========================================== */

  const Contacts = {
    getAll: function () {
      return Store.get('contacts', []);
    },

    add: function (data) {
      var contacts = this.getAll();
      data.id = Date.now();
      contacts.push(data);
      Store.set('contacts', contacts);
      addActivity('Contact Added', data.name + ' was added as an emergency contact');
      return data;
    },

    remove: function (id) {
      var contacts = this.getAll().filter(function (c) { return c.id !== id; });
      Store.set('contacts', contacts);
    },

    render: function (containerId) {
      var container = document.getElementById(containerId);
      if (!container) return;

      var contacts = this.getAll();

      if (contacts.length === 0) {
        container.innerHTML =
          '<div class="no-contacts">' +
          '<i class="bi bi-people"></i>' +
          '<p>No emergency contacts yet. Add your first contact to get started.</p>' +
          '</div>';
        return;
      }

      var html = '';
      contacts.forEach(function (c) {
        var initials = c.name.split(' ').map(function (w) { return w[0]; }).join('').substring(0, 2).toUpperCase();
        html +=
          '<div class="contact-card" data-id="' + c.id + '">' +
          '<div class="contact-avatar">' + initials + '</div>' +
          '<div class="contact-info">' +
          '<h5>' + escapeHtml(c.name) + '</h5>' +
          '<div class="contact-phone"><i class="bi bi-telephone me-1"></i>' + escapeHtml(c.phone) + '</div>' +
          '<div class="contact-relationship">' + escapeHtml(c.relationship || 'Emergency Contact') + '</div>' +
          '</div>' +
          '<div class="contact-actions">' +
          '<button class="btn-call" title="Call ' + escapeHtml(c.name) + '" onclick="window.EmergencyApp.callContact(\'' + escapeHtml(c.phone) + '\')"><i class="bi bi-telephone-fill"></i></button>' +
          '<button class="btn-delete-contact" title="Remove" onclick="window.EmergencyApp.deleteContact(' + c.id + ')"><i class="bi bi-trash3"></i></button>' +
          '</div>' +
          '</div>';
      });

      container.innerHTML = html;
    }
  };

  function escapeHtml(text) {
    var div = document.createElement('div');
    div.textContent = text;
    return div.innerHTML;
  }

  /* ==========================================
     LOCATION MODULE
     ========================================== */

  var LocationModule = {
    coords: null,
    status: 'pending',

    fetch: function () {
      var self = this;
      var coordEl = document.getElementById('coord-display');
      var statusEl = document.getElementById('loc-status');

      if ('geolocation' in navigator) {
        navigator.geolocation.getCurrentPosition(
          function (pos) {
            self.coords = { lat: pos.coords.latitude.toFixed(6), lng: pos.coords.longitude.toFixed(6) };
            self.status = 'active';
            self.updateUI();
          },
          function () {
            self.useMock();
          },
          { timeout: 5000, maximumAge: 60000 }
        );
      } else {
        self.useMock();
      }
    },

    useMock: function () {
      this.coords = { lat: '40.7128° N', lng: '74.0060° W' };
      this.status = 'active';
      this.updateUI();
    },

    updateUI: function () {
      var latEl = document.getElementById('coord-lat');
      var lngEl = document.getElementById('coord-lng');
      var statusEl = document.getElementById('loc-status');

      if (latEl) latEl.textContent = this.coords.lat;
      if (lngEl) lngEl.textContent = this.coords.lng;
      if (statusEl) {
        statusEl.textContent = this.status === 'active' ? 'Active' : 'Pending';
        statusEl.className = 'loc-status ' + this.status;
      }
    },

    share: function () {
      if (!this.coords) {
        showToast('Location not available yet. Please wait...', 'warning');
        return;
      }
      addActivity('Location Shared', 'Current location was shared');
      showToast('Location shared successfully! Your emergency contacts have been notified.', 'success', 'Location Shared');
    }
  };

  /* ==========================================
     SOS SYSTEM
     ========================================== */

  function activateSOS() {
    closeModal('sosModal');
    addActivity('SOS Alert', 'Emergency SOS was activated');
    showToast('Emergency alert activated successfully! Services have been notified. (This is a prototype demo.)', 'error', 'SOS Activated');
  }

  /* ==========================================
     MOCK SERVICE ACTIONS
     ========================================== */

  function callService(serviceName) {
    showToast('Dialing ' + serviceName + '... (Demo mode — no real call placed)', 'info', 'Calling ' + serviceName);
    addActivity('Service Call', serviceName + ' was contacted');
  }

  function callContact(phone) {
    showToast('Calling ' + phone + '... (Demo mode)', 'info', 'Dialing');
  }

  /* ==========================================
     DASHBOARD INITIALIZATION
     ========================================== */

  function initDashboard() {
    if (!Auth.isLoggedIn()) {
      window.location.href = 'login.html';
      return;
    }

    var user = Auth.getCurrentUser();
    if (user) {
      var nameEls = $$('.user-display-name');
      nameEls.forEach(function (el) { el.textContent = user.fullName || user.username; });

      var avatarEls = $$('.user-avatar');
      avatarEls.forEach(function (el) {
        var initials = (user.fullName || user.username || 'U').split(' ').map(function (w) { return w[0]; }).join('').substring(0, 2).toUpperCase();
        el.textContent = initials;
      });
    }

    Contacts.render('contacts-list');
    LocationModule.fetch();
    renderActivity();
  }

  function renderActivity() {
    var container = document.getElementById('activity-list');
    if (!container) return;

    var activities = Store.get('activities', []);

    if (activities.length === 0) {
      container.innerHTML =
        '<div class="no-activity">' +
        '<i class="bi bi-clock-history" style="font-size:1.5rem;color:var(--gray-300);display:block;margin-bottom:0.5rem;"></i>' +
        'No recent activity' +
        '</div>';
      return;
    }

    var iconMap = {
      'SOS Alert': 'sos',
      'Location Shared': 'location',
      'Contact Added': 'contact',
      'Service Call': 'location'
    };

    var iconBiMap = {
      'SOS Alert': 'bi-exclamation-triangle',
      'Location Shared': 'bi-geo-alt',
      'Contact Added': 'bi-person-plus',
      'Service Call': 'bi-telephone'
    };

    var html = '';
    var show = activities.slice(0, 10);
    show.forEach(function (a) {
      var cls = iconMap[a.action] || 'location';
      var bi = iconBiMap[a.action] || 'bi-circle';
      html +=
        '<div class="activity-item">' +
        '<div class="activity-icon ' + cls + '"><i class="bi ' + bi + '"></i></div>' +
        '<div class="activity-info">' +
        '<h6>' + escapeHtml(a.action) + '</h6>' +
        '<p>' + escapeHtml(a.detail) + '</p>' +
        '</div>' +
        '<span class="activity-time">' + formatTimeAgo(a.time) + '</span>' +
        '</div>';
    });

    container.innerHTML = html;
  }

  /* ==========================================
     LOGIN PAGE
     ========================================== */

  function initLoginPage() {
    if (Auth.isLoggedIn()) {
      window.location.href = 'dashboard.html';
      return;
    }

    var form = $('#loginForm');
    if (!form) return;

    form.addEventListener('submit', function (e) {
      e.preventDefault();

      var emailInput = $('#login-email');
      var passInput = $('#login-password');
      var emailMsg = $('#login-email-error');
      var passMsg = $('#login-pass-error');
      var submitBtn = $('#login-submit');

      clearError(emailInput, emailMsg);
      clearError(passInput, passMsg);

      var valid = true;

      if (!emailInput.value.trim()) {
        showError(emailInput, emailMsg, 'Email or username is required');
        valid = false;
      } else if (emailInput.value.includes('@') && !validateEmail(emailInput.value.trim())) {
        showError(emailInput, emailMsg, 'Please enter a valid email address');
        valid = false;
      }

      if (!passInput.value) {
        showError(passInput, passMsg, 'Password is required');
        valid = false;
      } else if (passInput.value.length < 6) {
        showError(passInput, passMsg, 'Password must be at least 6 characters');
        valid = false;
      }

      if (!valid) return;

      submitBtn.classList.add('loading');
      submitBtn.disabled = true;

      setTimeout(function () {
        var result = Auth.loginUser(emailInput.value.trim(), passInput.value);
        submitBtn.classList.remove('loading');
        submitBtn.disabled = false;

        if (result.success) {
          showToast(result.message, 'success');
          setTimeout(function () {
            window.location.href = 'dashboard.html';
          }, 800);
        } else {
          showToast(result.message, 'error');
        }
      }, 1200);
    });
  }

  /* ==========================================
     REGISTER PAGE
     ========================================== */

  function initRegisterPage() {
    var form = $('#registerForm');
    if (!form) return;

    var passInput = $('#reg-password');
    if (passInput) {
      passInput.addEventListener('input', function () {
        updateStrengthMeter(this.value);
      });
    }

    form.addEventListener('submit', function (e) {
      e.preventDefault();

      var fields = {
        fullName: { el: $('#reg-fullname'), msg: $('#reg-fullname-error'), label: 'Full name' },
        email: { el: $('#reg-email'), msg: $('#reg-email-error'), label: 'Email address' },
        phone: { el: $('#reg-phone'), msg: $('#reg-phone-error'), label: 'Phone number' },
        username: { el: $('#reg-username'), msg: $('#reg-username-error'), label: 'Username' },
        password: { el: $('#reg-password'), msg: $('#reg-pass-error'), label: 'Password' },
        confirmPassword: { el: $('#reg-confirm-password'), msg: $('#reg-confirm-error'), label: 'Confirm password' }
      };

      var termsCheck = $('#reg-terms');
      var termsMsg = $('#reg-terms-error');

      Object.keys(fields).forEach(function (key) {
        clearError(fields[key].el, fields[key].msg);
      });
      if (termsMsg) { termsMsg.textContent = ''; termsMsg.classList.remove('visible'); }

      var valid = true;

      if (!fields.fullName.el.value.trim()) {
        showError(fields.fullName.el, fields.fullName.msg, fields.fullName.label + ' is required');
        valid = false;
      }

      if (!fields.email.el.value.trim()) {
        showError(fields.email.el, fields.email.msg, fields.email.label + ' is required');
        valid = false;
      } else if (!validateEmail(fields.email.el.value.trim())) {
        showError(fields.email.el, fields.email.msg, 'Please enter a valid email address');
        valid = false;
      }

      if (!fields.phone.el.value.trim()) {
        showError(fields.phone.el, fields.phone.msg, fields.phone.label + ' is required');
        valid = false;
      } else if (!validatePhone(fields.phone.el.value.trim())) {
        showError(fields.phone.el, fields.phone.msg, 'Please enter a valid phone number (7-15 digits)');
        valid = false;
      }

      if (!fields.username.el.value.trim()) {
        showError(fields.username.el, fields.username.msg, fields.username.label + ' is required');
        valid = false;
      } else if (fields.username.el.value.trim().length < 3) {
        showError(fields.username.el, fields.username.msg, 'Username must be at least 3 characters');
        valid = false;
      }

      if (!fields.password.el.value) {
        showError(fields.password.el, fields.password.msg, fields.password.label + ' is required');
        valid = false;
      } else if (fields.password.el.value.length < 8) {
        showError(fields.password.el, fields.password.msg, 'Password must be at least 8 characters');
        valid = false;
      }

      if (!fields.confirmPassword.el.value) {
        showError(fields.confirmPassword.el, fields.confirmPassword.msg, 'Please confirm your password');
        valid = false;
      } else if (fields.confirmPassword.el.value !== fields.password.el.value) {
        showError(fields.confirmPassword.el, fields.confirmPassword.msg, 'Passwords do not match');
        valid = false;
      }

      if (!termsCheck.checked) {
        if (termsMsg) {
          termsMsg.textContent = 'You must agree to the Terms and Conditions';
          termsMsg.classList.add('visible');
        }
        valid = false;
      }

      if (!valid) return;

      var submitBtn = $('#register-submit');
      submitBtn.classList.add('loading');
      submitBtn.disabled = true;

      setTimeout(function () {
        var result = Auth.registerUser({
          fullName: fields.fullName.el.value.trim(),
          email: fields.email.el.value.trim(),
          phone: fields.phone.el.value.trim(),
          username: fields.username.el.value.trim(),
          password: fields.password.el.value,
          emergencyContactName: $('#reg-emergency-name') ? $('#reg-emergency-name').value.trim() : '',
          emergencyContactPhone: $('#reg-emergency-phone') ? $('#reg-emergency-phone').value.trim() : ''
        });

        submitBtn.classList.remove('loading');
        submitBtn.disabled = false;

        if (result.success) {
          showToast(result.message + ' Redirecting to login...', 'success');
          form.reset();
          updateStrengthMeter('');
          setTimeout(function () {
            window.location.href = 'login.html';
          }, 1800);
        } else {
          showToast(result.message, 'error');
        }
      }, 1500);
    });
  }

  /* ==========================================
     ADD CONTACT MODAL
     ========================================== */

  function initAddContactModal() {
    var form = $('#addContactForm');
    if (!form) return;

    form.addEventListener('submit', function (e) {
      e.preventDefault();

      var name = $('#contact-name').value.trim();
      var phone = $('#contact-phone').value.trim();
      var relationship = $('#contact-relationship').value.trim();

      if (!name || !phone) {
        showToast('Please fill in name and phone number', 'warning');
        return;
      }

      Contacts.add({
        name: name,
        phone: phone,
        relationship: relationship || 'Emergency Contact'
      });

      Contacts.render('contacts-list');
      closeModal('addContactModal');
      form.reset();
      showToast('Emergency contact added successfully!', 'success');
    });
  }

  /* ==========================================
     GLOBAL API (for inline onclick handlers)
     ========================================== */

  window.EmergencyApp = {
    logout: Auth.logout,
    activateSOS: activateSOS,
    callService: callService,
    callContact: callContact,
    openModal: openModal,
    closeModal: closeModal,
    togglePassword: togglePassword,
    toggleMobileMenu: toggleMobileMenu,
    shareLocation: function () { LocationModule.share(); },
    sosConfirm: function () { openModal('sosModal'); },
    deleteContact: function (id) {
      if (confirm('Remove this emergency contact?')) {
        Contacts.remove(id);
        Contacts.render('contacts-list');
        showToast('Contact removed', 'info');
      }
    }
  };

  /* ==========================================
     DOM READY
     ========================================== */

  document.addEventListener('DOMContentLoaded', function () {
    var page = detectPage();

    /* Close modals on overlay click */
    $$('.modal-overlay').forEach(function (overlay) {
      overlay.addEventListener('click', function (e) {
        if (e.target === overlay) {
          overlay.classList.remove('active');
          document.body.style.overflow = '';
        }
      });
    });

    /* Escape key closes modals */
    document.addEventListener('keydown', function (e) {
      if (e.key === 'Escape') closeAllModals();
    });

    /* Mobile overlay click */
    var mobileOverlay = $('.mobile-overlay');
    if (mobileOverlay) {
      mobileOverlay.addEventListener('click', function () {
        toggleMobileMenu();
      });
    }

    if (page === 'login') {
      initLoginPage();
    } else if (page === 'register') {
      initRegisterPage();
    } else if (page === 'dashboard') {
      initDashboard();
      initAddContactModal();
    }
  });

})();
