'use strict';

const dialog = document.querySelector('#app-preview');
const language = document.querySelector('#preview-language');
const source = document.querySelector('#sample-source');
const run = document.querySelector('#run-demo');
const status = document.querySelector('#demo-status');
const progress = document.querySelector('#demo-progress');
const hint = document.querySelector('#preview-hint');
const listen = document.querySelector('#listen');
let timer;
let completed = false;
let opener;

const copy = {
  en: { heading: 'Sample readings', waiting: 'Your sample readings will appear here.', summary: 'The demonstration is complete. Review all seven sample readings. A real water sample needs validated testing before a drinking-water decision.', listen: 'Listen to summary', lang: 'en-LK' },
  si: { heading: 'සාම්පල කියවීම්', waiting: 'ඔබගේ සාම්පල කියවීම් මෙහි දිස්වනු ඇත.', summary: 'ආදර්ශනය සම්පූර්ණයි. සාම්පල කියවීම් හතම සමාලෝචනය කරන්න. පානීය ජලය පිළිබඳ තීරණයක් ගැනීමට පෙර සැබෑ ජල සාම්පලයක් වලංගු පරීක්ෂණයකට ලක් කළ යුතුය.', listen: 'සාරාංශයට සවන් දෙන්න', lang: 'si-LK' },
  ta: { heading: 'மாதிரி அளவீடுகள்', waiting: 'உங்கள் மாதிரி அளவீடுகள் இங்கே தோன்றும்.', summary: 'செயல்விளக்கம் முடிந்தது. ஏழு மாதிரி அளவீடுகளையும் மதிப்பாய்வு செய்யுங்கள். குடிநீர் குறித்த முடிவுக்கு முன் உண்மையான நீர் மாதிரிக்கு சரிபார்க்கப்பட்ட பரிசோதனை தேவை.', listen: 'சுருக்கத்தைக் கேளுங்கள்', lang: 'ta-LK' }
};
const samples = {
  tap: ['7.2', '0.8 NTU', '180 ppm', '360 µS/cm', '95 mg/L', '4 Pt-Co', '27 °C'],
  well: ['6.8', '2.1 NTU', '420 ppm', '840 µS/cm', '220 mg/L', '8 Pt-Co', '28 °C'],
  ground: ['7.5', '3.4 NTU', '310 ppm', '620 µS/cm', '165 mg/L', '12 Pt-Co', '26 °C']
};
const labels = ['pH', 'Turbidity', 'TDS', 'Conductivity', 'Hardness', 'Color', 'Temperature'];

function showReadings(values) {
  const container = document.querySelector('#readings');
  container.replaceChildren(...labels.map((label, index) => {
    const row = document.createElement('div');
    row.className = 'reading';
    const name = document.createElement('span');
    name.textContent = label;
    const value = document.createElement('strong');
    value.textContent = values?.[index] ?? '—';
    row.append(name, value);
    return row;
  }));
}

function updateLanguage() {
  const selected = copy[language.value];
  document.querySelector('#result-heading').textContent = selected.heading;
  document.querySelector('.phone-preview').lang = language.value;
  hint.textContent = completed ? selected.summary : selected.waiting;
  listen.textContent = selected.listen;
  const voices = window.speechSynthesis?.getVoices() ?? [];
  const supported = voices.some(voice => voice.lang.startsWith(language.value));
  listen.disabled = !completed || !supported;
  listen.title = supported ? '' : 'A voice for this language is unavailable on this device.';
}

function resetDemo() {
  clearTimeout(timer);
  window.speechSynthesis?.cancel();
  completed = false;
  run.disabled = false;
  source.disabled = false;
  progress.style.width = '0%';
  status.textContent = 'Choose a source and start the demonstration.';
  showReadings();
  updateLanguage();
}

function openPreview(button, locale = 'en') {
  opener = button;
  language.value = locale;
  resetDemo();
  dialog.showModal();
  document.body.classList.add('modal-open');
}

document.querySelectorAll('[data-preview]').forEach(button => button.addEventListener('click', () => openPreview(button)));
document.querySelectorAll('[data-language]').forEach(button => button.addEventListener('click', () => openPreview(button, button.dataset.language)));
document.querySelector('.dialog-close').addEventListener('click', () => dialog.close());
dialog.addEventListener('click', event => {
  const bounds = dialog.getBoundingClientRect();
  if (event.target === dialog && (event.clientX < bounds.left || event.clientX > bounds.right || event.clientY < bounds.top || event.clientY > bounds.bottom)) dialog.close();
});
dialog.addEventListener('close', () => {
  resetDemo();
  document.body.classList.remove('modal-open');
  opener?.focus();
});
language.addEventListener('change', () => { window.speechSynthesis?.cancel(); updateLanguage(); });
source.addEventListener('change', resetDemo);
window.speechSynthesis?.addEventListener('voiceschanged', updateLanguage);

run.addEventListener('click', () => {
  resetDemo();
  run.disabled = true;
  source.disabled = true;
  const steps = ['Sample placed on the tray.', 'Demonstrating the seven-parameter probe test.', 'Preparing your sample summary.'];
  let step = 0;
  function advance() {
    if (step < steps.length) {
      status.textContent = steps[step];
      progress.style.width = `${(step + 1) * 30}%`;
      step++;
      timer = setTimeout(advance, 850);
      return;
    }
    completed = true;
    progress.style.width = '100%';
    showReadings(samples[source.value]);
    status.textContent = 'Demonstration complete. Sample readings are ready.';
    run.disabled = false;
    source.disabled = false;
    updateLanguage();
  }
  advance();
});
listen.addEventListener('click', () => {
  window.speechSynthesis.cancel();
  const speech = new SpeechSynthesisUtterance(copy[language.value].summary);
  speech.lang = copy[language.value].lang;
  speech.voice = window.speechSynthesis.getVoices().find(voice => voice.lang.startsWith(language.value));
  window.speechSynthesis.speak(speech);
});

const menuButton = document.querySelector('.menu-toggle');
const menu = document.querySelector('#mobile-menu');
function closeMenu() { menu.hidden = true; menuButton.setAttribute('aria-expanded', 'false'); menuButton.setAttribute('aria-label', 'Open navigation'); }
menuButton.addEventListener('click', () => {
  menu.hidden = !menu.hidden;
  menuButton.setAttribute('aria-expanded', String(!menu.hidden));
  menuButton.setAttribute('aria-label', menu.hidden ? 'Open navigation' : 'Close navigation');
});
menu.addEventListener('click', event => { if (event.target.closest('a,button')) closeMenu(); });
document.addEventListener('keydown', event => { if (event.key === 'Escape' && !menu.hidden) { closeMenu(); menuButton.focus(); } });
document.addEventListener('click', event => { if (!event.target.closest('#n316')) closeMenu(); });

function navigateToHash() {
  const name = location.hash.slice(1);
  const target = [...document.querySelectorAll('[data-anchor]')].find(element => element.dataset.anchor === name);
  target?.scrollIntoView({ behavior: matchMedia('(prefers-reduced-motion: reduce)').matches ? 'instant' : 'smooth' });
}
document.querySelectorAll('a[href^="#"]').forEach(link => link.addEventListener('click', event => {
  event.preventDefault();
  history.pushState(null, '', link.getAttribute('href'));
  navigateToHash();
}));
window.addEventListener('hashchange', navigateToHash);
window.addEventListener('popstate', navigateToHash);
if (location.hash) requestAnimationFrame(navigateToHash);
showReadings();
updateLanguage();

function fitDesktop() {
  const width = document.documentElement.clientWidth;
  document.documentElement.style.setProperty("--page-scale", String(Math.min(1, width / 1440)));
}
window.addEventListener("resize", fitDesktop);
fitDesktop();

// Reveal each content group once, without hiding content when JavaScript is unavailable.
const motionPreference = matchMedia('(prefers-reduced-motion: reduce)');
const entranceTargets = document.querySelectorAll(
  '.section > .text, .card-row > .node, #n45, #n55, #n57, #n66, #n153, #n211, #n294'
);
let entranceObserver;

function configureEntrances() {
  entranceObserver?.disconnect();
  if (motionPreference.matches) {
    entranceTargets.forEach(element => element.classList.remove('motion-enter'));
    return;
  }
  if (!('IntersectionObserver' in window)) return;

  entranceObserver = new IntersectionObserver(entries => {
    entries.forEach(entry => {
      if (!entry.isIntersecting) return;
      const element = entry.target;
      element.classList.add('motion-enter');
      element.dataset.revealed = 'true';
      entranceObserver.unobserve(element);
    });
  }, { threshold: 0.08 });

  entranceTargets.forEach(element => {
    if (element.dataset.revealed) return;
    const siblings = [...element.parentElement.children].filter(child =>
      child.matches('.text, .card-row > .node')
    );
    const delay = Math.min(Math.max(siblings.indexOf(element), 0) * 65, 260);
    element.style.setProperty('--entrance-delay', `${delay}ms`);
    entranceObserver.observe(element);
  });
}

motionPreference.addEventListener('change', configureEntrances);
configureEntrances();

// Keyboard navigation must never wait for a decorative entrance animation.
document.addEventListener('focusin', event => {
  event.target.closest('.motion-enter')?.classList.remove('motion-enter');
});

// Highlight the section currently passing through the upper part of the viewport.
const sectionLinks = document.querySelectorAll('#n316 > a[href^="#"]:not(#n323)');
if ('IntersectionObserver' in window) {
  const navigationObserver = new IntersectionObserver(entries => {
    const current = entries.find(entry => entry.isIntersecting);
    if (!current) return;
    sectionLinks.forEach(link => {
      const active = link.hash === `#${current.target.dataset.anchor}`;
      if (active) link.setAttribute('aria-current', 'location');
      else link.removeAttribute('aria-current');
    });
  }, { rootMargin: '-15% 0px -65% 0px', threshold: 0 });
  document.querySelectorAll('.section[data-anchor]').forEach(section => navigationObserver.observe(section));
}
