document.addEventListener('DOMContentLoaded', function() {
    const tabButtons = document.querySelectorAll('.tab-btn');
    const tabPanels = document.querySelectorAll('.tab-panel');
    const priceToggleBtns = document.querySelectorAll('.price-toggle-btn');
    const priceModal = document.getElementById('price-modal');
    const closeModal = document.getElementById('close-modal');
    const voucherInput = document.getElementById('voucher-code');

    // Cookie functions
    function setCookie(name, value, hours) {
        const expires = new Date();
        expires.setTime(expires.getTime() + (hours * 60 * 60 * 1000));
        document.cookie = name + '=' + value + ';expires=' + expires.toUTCString() + ';path=/';
    }

    function getCookie(name) {
        const nameEQ = name + '=';
        const ca = document.cookie.split(';');
        for (let i = 0; i < ca.length; i++) {
            let c = ca[i];
            while (c.charAt(0) == ' ') c = c.substring(1, c.length);
            if (c.indexOf(nameEQ) == 0) return c.substring(nameEQ.length, c.length);
        }
        return null;
    }

    function deleteCookie(name) {
        document.cookie = name + '=; expires=Thu, 01 Jan 1970 00:00:00 UTC; path=/;';
    }

    // Load saved voucher code on page load
    const savedVoucher = getCookie('lucoVoucherCode');
    if (savedVoucher && voucherInput) {
        voucherInput.value = savedVoucher;
    }

    // Tab functionality
    tabButtons.forEach(button => {
        button.addEventListener('click', function() {
            const targetTab = this.getAttribute('data-tab');

            // Remove active class from all buttons and panels
            tabButtons.forEach(btn => btn.classList.remove('active'));
            tabPanels.forEach(panel => panel.classList.remove('active'));

            // Add active class to clicked button and corresponding panel
            this.classList.add('active');
            document.getElementById(targetTab).classList.add('active');
        });
    });

    // Price modal functionality
    document.addEventListener('click', function(e) {
        if (e.target.classList.contains('price-toggle-btn') || e.target.closest('.price-toggle-btn')) {
            e.preventDefault();
            if (priceModal) {
                priceModal.classList.remove('hidden');
            }
        }
    });

    if (closeModal && priceModal) {
        closeModal.addEventListener('click', function() {
            priceModal.classList.add('hidden');
        });
    }

    // Close modal when clicking outside of modal content
    if (priceModal) {
        priceModal.addEventListener('click', function(e) {
            if (e.target === priceModal) {
                priceModal.classList.add('hidden');
            }
        });
    }

    // Handle form submissions
    const forms = document.querySelectorAll('.access-form');
    forms.forEach(form => {
        form.addEventListener('submit', function(e) {
            e.preventDefault();
            
            // Get the active tab
            const activeTab = document.querySelector('.tab-panel.active').id;
            
            if (activeTab === 'voucher') {
                const voucherCode = document.getElementById('voucher-code').value;
                if (voucherCode.trim()) {
                    // Save voucher code to cookie for 24 hours
                    setCookie('lucoVoucherCode', voucherCode.trim(), 24);
                    // alert('Connecting with voucher code: ' + voucherCode);
                } else {
                    alert('Please enter a voucher code');
                }
            } else if (activeTab === 'member') {
                const username = document.getElementById('username').value;
                const password = document.getElementById('password').value;
                
                if (username.trim() && password.trim()) {
                    // alert('Connecting as member: ' + username);
                    console.log('ok')
                } else {
                    alert('Please enter both username and password');
                }
            }
        });
    });

    // Auto-save voucher code as user types (for better persistence)
    if (voucherInput) {
        voucherInput.addEventListener('input', function() {
            const value = this.value.trim();
            if (value) {
                setCookie('lucoVoucherCode', value, 24);
            } else {
                deleteCookie('lucoVoucherCode');
            }
        });
    }
});