-- Retire the unused baseline table while preserving data or dependencies
-- that may have been added outside the application.
do $$
begin
  if to_regclass('societies') is null then
    return;
  end if;

  -- Keep the emptiness check and drop atomic. Skip a table in active use.
  lock table societies in access exclusive mode nowait;
  if exists (select 1 from societies) then
    raise notice 'Keeping societies because it contains rows';
    return;
  end if;

  drop table societies restrict;
exception
  when lock_not_available or dependent_objects_still_exist then
    raise notice 'Keeping societies: %', sqlerrm;
end;
$$;
