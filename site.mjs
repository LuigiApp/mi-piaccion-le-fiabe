import { config } from './config.mjs';

const form = document.querySelector('#reply');
const counts = document.querySelector('#counts');
const submit = form.querySelector('button[type="submit"]');
const status = document.querySelector('#status');
const field = name => form.elements.namedItem(name);
let pending = false;
let done = false;
let configured = false;
try {
  const endpoint = new URL(config.endpoint);
  configured = endpoint.protocol === 'https:' && endpoint.pathname.endsWith('/rest/v1/rpc/submit_rsvp')
    && !endpoint.username && !endpoint.password && !endpoint.search && !endpoint.hash
    && config.publishableKey.startsWith('sb_publishable_');
} catch { /* Il pulsante resta inattivo finché la configurazione non è completa. */ }

function show(text, kind = 'notice', focus = false) {
  status.dataset.kind = kind;
  status.textContent = text;
  if (focus) status.focus();
}
function attending() { return field('attendance').value === 'yes'; }
function numericFields() {
  counts.hidden = !attending();
  counts.disabled = !attending();
}
function clearCustom() {
  for (const name of ['full_name', 'adults', 'vegetarians', 'phone']) field(name).setCustomValidity('');
}
function updateVegetarianLimit() {
  const adults = field('adults').valueAsNumber;
  const children = field('children').valueAsNumber;
  const max = Number.isInteger(adults) && Number.isInteger(children) ? Math.min(30, Math.max(0, adults + children)) : 30;
  field('vegetarians').max = String(max);
  if (attending() && field('vegetarians').valueAsNumber > max) {
    field('vegetarians').setCustomValidity('I vegetariani non possono superare la somma di adulti e bambini.');
  }
}
function updateForm() { numericFields(); clearCustom(); updateVegetarianLimit(); }
form.addEventListener('change', updateForm);
form.addEventListener('input', updateForm);
updateVegetarianLimit();
numericFields();
submit.disabled = !configured;
if (!configured) show('Il modulo non è ancora attivo.');

form.addEventListener('submit', async event => {
  event.preventDefault();
  if (pending || done || !configured) return;
  clearCustom();
  const yes = attending();
  const fullName = field('full_name').value.trim().replace(/\s+/gu, ' ');
  const phone = field('phone').value.trim();
  const adults = yes ? field('adults').valueAsNumber : 0;
  const children = yes ? field('children').valueAsNumber : 0;
  const vegetarians = yes ? field('vegetarians').valueAsNumber : 0;
  if (fullName.length < 3 || !fullName.includes(' ')) field('full_name').setCustomValidity('Inserisci nome e cognome.');
  if (!/^\+?[0-9() .-]+$/.test(phone) || !/^\d{6,15}$/.test(phone.replace(/\D/g, ''))) {
    field('phone').setCustomValidity('Inserisci un numero di telefono valido (da 6 a 15 cifre).');
  }
  if (yes && (adults + children < 1 || adults + children > 30)) {
    field('adults').setCustomValidity('Indica da 1 a 30 partecipanti in totale.');
  }
  if (yes && vegetarians > adults + children) {
    field('vegetarians').setCustomValidity('I vegetariani non possono superare il totale dei partecipanti.');
  }
  if (!form.reportValidity()) return;
  const payload = { p_attending: yes, p_full_name: fullName, p_adults: adults, p_children: children,
    p_vegetarians: vegetarians, p_email: field('email').value.trim().toLowerCase(), p_phone: phone };
  pending = true;
  submit.disabled = true;
  submit.textContent = 'Registrazione…';
  form.setAttribute('aria-busy', 'true');
  show('Invio in corso…');
  try {
    const response = await fetch(config.endpoint, {
      method: 'POST', credentials: 'omit', cache: 'no-store', redirect: 'error',
      headers: { apikey: config.publishableKey, 'Content-Type': 'application/json' },
      signal: AbortSignal.timeout(12000), body: JSON.stringify(payload),
    });
    if (response.status === 409) {
      show('Non è stato possibile registrare la risposta con questa email. Controlla l’indirizzo o contatta chi organizza se hai già risposto.', 'error', true);
      return;
    }
    if (!response.ok || await response.json() !== true) throw new Error('Invio non confermato');
    done = true;
    document.querySelector('#rsvp-label').textContent = 'Risposta registrata';
    form.reset();
    form.hidden = true;
    show('Grazie! La tua risposta è stata registrata.', 'success', true);
  } catch {
    show('Non è stato possibile verificare il salvataggio. Riprova: la stessa mail non verrà registrata due volte.', 'error', true);
  } finally {
    pending = false;
    submit.textContent = 'Conferma';
    submit.disabled = done;
    form.removeAttribute('aria-busy');
  }
});
