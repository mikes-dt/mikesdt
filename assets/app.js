// 1) Supabase: Project Settings -> API (URL + anon/public kulcs). A service_role kulcsot SOHA ne ide.
const SUPABASE_URL = 'https://xybmzuuwpmbwyeqpxqot.supabase.co';
const SUPABASE_ANON_KEY = 'sb_publishable_2fyqTEhPOznp5AxEqzodGA_dp6FR2yQ';
// 2) Jogosultságok: kulcs = az adatbázisban tárolt név, érték = amit az elnök lát
const JOGOK = { hirek_iras: 'Hírek írása és szerkesztése' };

const sb = supabase.createClient(SUPABASE_URL, SUPABASE_ANON_KEY);
const $ = (s) => document.querySelector(s);
const esc = (t) => String(t ?? '').replace(/[&<>"']/g, c => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const datum = (d) => new Date(d).toLocaleDateString('hu-HU');

async function aktualis() {
  const { data: { session } } = await sb.auth.getSession();
  if (!session) return null;
  const { data: profil } = await sb.from('profiles').select('*').eq('id', session.user.id).single();
  const { data: jogok } = await sb.from('jogosultsagok').select('jog').eq('user_id', session.user.id);
  return { user: session.user, profil, jogok: (jogok || []).map(j => j.jog) };
}
async function kilep() { await sb.auth.signOut(); location.href = 'index.html'; }
