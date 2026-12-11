-- Supabase -> SQL Editor: az egészet egyszerre futtasd le.
create table profiles (
  id uuid primary key references auth.users on delete cascade,
  nev text, email text,
  is_elnok boolean not null default false,
  jovahagyott boolean not null default false,
  letrehozva timestamptz default now()
);
create table jogosultsagok (
  user_id uuid references profiles(id) on delete cascade,
  jog text not null,
  primary key (user_id, jog)
);
create table hirek (
  id bigint generated always as identity primary key,
  cim text not null, szoveg text, kozzetett boolean default false,
  szerzo uuid references profiles(id) default auth.uid(),
  letrehozva timestamptz default now()
);

create function is_elnok() returns boolean language sql security definer set search_path = public stable as $$
  select coalesce((select is_elnok from profiles where id = auth.uid()), false);
$$;
create function van_jogom(j text) returns boolean language sql security definer set search_path = public stable as $$
  select is_elnok() or exists (
    select 1 from jogosultsagok where user_id = auth.uid() and jog = j
      and (select jovahagyott from profiles where id = auth.uid()));
$$;
create function uj_felhasznalo() returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into profiles (id, nev, email) values (new.id, new.raw_user_meta_data->>'nev', new.email);
  return new;
end $$;
create trigger on_auth_user_created after insert on auth.users for each row execute function uj_felhasznalo();

alter table profiles enable row level security;
alter table jogosultsagok enable row level security;
alter table hirek enable row level security;

create policy "profil olvasas" on profiles for select using (id = auth.uid() or is_elnok());
create policy "profil kezeles" on profiles for update using (is_elnok());
create policy "jog olvasas" on jogosultsagok for select using (user_id = auth.uid() or is_elnok());
create policy "jog kezeles" on jogosultsagok for all using (is_elnok()) with check (is_elnok());
create policy "hir olvasas" on hirek for select using (kozzetett or van_jogom('hirek_iras'));
create policy "hir iras" on hirek for insert with check (van_jogom('hirek_iras'));
create policy "hir szerkesztes" on hirek for update using (van_jogom('hirek_iras'));
create policy "hir torles" on hirek for delete using (van_jogom('hirek_iras'));

-- Az ELSŐ elnököt egyszer kézzel kell kijelölni (előbb regisztrálj az oldalon):
-- update profiles set is_elnok = true, jovahagyott = true where email = 'az.elnok@email.hu';
