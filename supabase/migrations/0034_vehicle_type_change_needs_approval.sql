-- An approved captain can ask to change their vehicle type, but the change only
-- takes effect once an admin approves it. The captain's request lands in
-- pending_vehicle_type; vehicle_type stays as-is until an admin copies it over.
-- Captains who aren't approved yet can set their type freely (that's just
-- their registration).

alter table public.captains
  add column if not exists pending_vehicle_type text;

alter table public.captains
  drop constraint if exists captains_pending_vehicle_type_check;
alter table public.captains
  add constraint captains_pending_vehicle_type_check
  check (pending_vehicle_type is null
         or pending_vehicle_type in ('economy', 'comfort', 'family', 'motorcycle'));

create or replace function public.stage_vehicle_type_change()
returns trigger
language plpgsql
as $$
begin
  if current_user = 'authenticated'
     and new.vehicle_type is distinct from old.vehicle_type
     and old.vehicle_type is not null
     and old.status = 'approved' then
    new.pending_vehicle_type := new.vehicle_type;
    new.vehicle_type := old.vehicle_type;
  end if;
  return new;
end;
$$;

drop trigger if exists trg_stage_vehicle_type_change on public.captains;
create trigger trg_stage_vehicle_type_change
  before update on public.captains
  for each row
  execute function public.stage_vehicle_type_change();

-- Admin approval, run from the Supabase SQL editor (or the service role):
--   update public.captains
--   set vehicle_type = pending_vehicle_type, pending_vehicle_type = null
--   where id = '<captain uuid>' and pending_vehicle_type is not null;
