-- v32: voucher kuralları için VIP listesinde görünen kısa etiket
alter table public.hotel_vip_rules
  add column if not exists label text not null default '' check (char_length(label) <= 3);
