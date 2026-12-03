import { createClient } from '@supabase/supabase-js';

// Rol önizlemede veri yazılmaz: istekler yöneticinin yetkisiyle gideceği için burada kesilir
let readOnly = false;
export const setReadOnly = v => { readOnly = v; };
const guardedFetch = (input, init) => {
  const url = String(input?.url || input);
  const write = !['GET', 'HEAD'].includes((init?.method || 'GET').toUpperCase());
  if (readOnly && write && /\/rest\/v1\/|\/storage\/v1\/object\/(?!sign\/)/.test(url))
    return Promise.resolve(new Response(JSON.stringify({ message: 'Önizleme modunda değişiklik yapılamaz.' }), { status: 400, headers: { 'Content-Type': 'application/json' } }));
  return fetch(input, init);
};

export const supabase = createClient(
  process.env.NEXT_PUBLIC_SUPABASE_URL,
  process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY,
  { global: { fetch: guardedFetch } }
);
