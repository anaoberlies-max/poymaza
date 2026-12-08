// Ligação ao Supabase. Copia estes dois valores de:
// Supabase → Project Settings → API (ou Data API).
// A "anon public key" foi feita para estar no site público: é seguro pô-la aqui,
// porque as regras de acesso (RLS) em supabase/schema.sql protegem os dados.
// NUNCA ponhas aqui a "service_role key".
window.POYMAZA_CONFIG = {
  supabaseUrl: "https://XXXX.supabase.co",
  supabaseAnonKey: "COLA_AQUI_A_ANON_PUBLIC_KEY"
};
