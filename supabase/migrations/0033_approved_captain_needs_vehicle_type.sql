-- A captain can't be approved without a vehicle type: an approved captain with
-- a null vehicle_type is never offered a trip (see send-trip-push and
-- AppStateProvider._maybeShowNextPendingRide), so approving someone before
-- they've picked car or motorcycle silently leaves them unusable.
-- Pending/rejected captains are unaffected, so existing rows don't conflict.

alter table public.captains
  add constraint captains_approved_needs_vehicle_type
  check (status <> 'approved' or vehicle_type is not null);
