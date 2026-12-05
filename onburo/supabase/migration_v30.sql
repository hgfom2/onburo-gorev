-- v30: otel tablolarında eksik tablo yetkileri (RLS kuralları aynen geçerli)
grant select, insert, update, delete
  on public.hotel_imports, public.hotel_reservations, public.duty_managers, public.hotel_events
  to authenticated;
