// Sunucu tarafındaki Supabase istekleri Next.js veri önbelleğine alınmasın.
// (Cron eski şablon listesini önbellekten okuyup görev üretemiyordu.)
export const noStoreFetch = (input, init) => fetch(input, { ...init, cache: 'no-store' });
