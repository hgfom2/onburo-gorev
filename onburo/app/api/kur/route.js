export const revalidate = 3600;
const SRC = 'https://www.tcmb.gov.tr/kurlar/today.xml';

export async function GET() {
  try {
    const r = await fetch(SRC, { next: { revalidate: 3600 } });
    if (!r.ok) throw new Error('kaynak');
    const xml = await r.text();
    const num = s => Number(String(s).replace(',', '.'));
    const rates = ['USD', 'EUR', 'GBP'].map(code => {
      const blk = new RegExp(`<Currency[^>]*Kod="${code}"[^>]*>([\\s\\S]*?)</Currency>`).exec(xml)?.[1] || '';
      const g = tag => num(new RegExp(`<${tag}>([^<]*)</${tag}>`).exec(blk)?.[1]);
      return { code, buy: g('ForexBuying'), sell: g('ForexSelling') };
    });
    if (rates.some(x => !(x.buy > 0 && x.sell > 0))) throw new Error('ayrıştırma');
    return Response.json({ date: /Tarih="([^"]+)"/.exec(xml)?.[1] || '', rates });
  } catch {
    return Response.json({ error: 'Kurlar alınamadı' }, { status: 502 });
  }
}
