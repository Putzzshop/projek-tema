// =========================================================
// PTERODACTYL 1.X CUSTOM THEME HELPER (REACT-SAFE)
// =========================================================

const CUSTOM_LOGO_PATH = '/assets/custom-theme/logo.svg';

const syncCustomTheme = (): void => {
    const isAuthPage = window.location.pathname.startsWith('/auth');
    const targetPage = isAuthPage ? 'auth' : 'panel';

    if (document.body.getAttribute('data-ptero-page') !== targetPage) {
        document.body.setAttribute('data-ptero-page', targetPage);
    }

    const defaultLogos = document.querySelectorAll<HTMLImageElement>(
        'img[src*="/assets/svgs/pterodactyl.svg"]'
    );
    defaultLogos.forEach((img) => {
        if (img.getAttribute('src') !== CUSTOM_LOGO_PATH) {
            img.setAttribute('src', CUSTOM_LOGO_PATH);
        }
    });
};

export const initCustomTheme = (): void => {
    const start = (): void => {
        syncCustomTheme();

        const observer = new MutationObserver(() => {
            syncCustomTheme();
        });

        const appRoot = document.getElementById('app') || document.body;
        observer.observe(appRoot, {
            childList: true,
            subtree: true,
        });

        window.addEventListener('popstate', syncCustomTheme);
    };

    if (document.readyState === 'loading') {
        document.addEventListener('DOMContentLoaded', start);
    } else {
        start();
    }
};
