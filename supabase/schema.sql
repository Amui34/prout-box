-- ============================================================================
--  Prout Box — Schéma Supabase (classement en ligne par pays + notation)
--  © 2026 Noa Madar
--
--  Modèle : pas de compte. Chaque appareil génère un identifiant secret
--  (device_id, uuid dans localStorage) qui sert de « jeton » : il permet de
--  publier, de voter une fois par prout, de signaler, et de supprimer SES prouts.
--
--  Toute l'API passe par des fonctions `security definer` (ci-dessous) :
--  les tables ne sont pas accessibles directement avec la clé publique.
--
--  À faire : Supabase → SQL Editor → coller ce fichier → Run.
--  Idempotent : peut être relancé sans casser.
-- ============================================================================

create extension if not exists pgcrypto;

-- ─────────────────────────────────────────────────────────────────────────
--  TABLES
-- ─────────────────────────────────────────────────────────────────────────

create table if not exists prouts (
  id            uuid primary key default gen_random_uuid(),
  device_id     uuid not null,
  initials      text not null check (initials ~ '^[A-Z]{3}$'),
  country       text not null check (country ~ '^[A-Z]{2}$'),
  species       text not null default '',
  city          text,                            -- ville approximative (facultative), ex. « Montpellier »
  jury          int  not null default 0 check (jury between 0 and 10000),
  path          text not null unique,            -- objet dans le bucket "prouts"
  mime          text not null default 'audio/mp4',
  votes_count   int  not null default 0,
  votes_sum     int  not null default 0,
  reports_count int  not null default 0,
  hidden        boolean not null default false,  -- masqué (signalements ou modération manuelle)
  created_at    timestamptz not null default now()
);
alter table prouts add column if not exists city text; -- ajout 1.1 (bases créées avant)
alter table prouts add column if not exists approved boolean not null default false; -- 1.3 : un prout n'entre au classement qu'après validation (admin_decide)
update prouts set approved = true where not approved and created_at < '2026-11-03'; -- les prouts publiés avant la 1.3 restent en ligne
create index if not exists prouts_pending_idx on prouts (created_at) where not approved and not hidden;
create index if not exists prouts_country_idx on prouts (country) where not hidden;
create index if not exists prouts_created_idx on prouts (created_at desc);

create table if not exists votes (
  prout_id   uuid not null references prouts(id) on delete cascade,
  device_id  uuid not null,
  stars      int  not null check (stars between 1 and 5),
  created_at timestamptz not null default now(),
  primary key (prout_id, device_id)
);

create table if not exists reports (
  prout_id   uuid not null references prouts(id) on delete cascade,
  device_id  uuid not null,
  reason     text not null default '',
  created_at timestamptz not null default now(),
  primary key (prout_id, device_id)
);

-- Initiales interdites (complétable depuis le dashboard)
create table if not exists banned_initials (word text primary key);
insert into banned_initials (word) values
  ('CUL'),('BIT'),('PUT'),('SEX'),('KKK'),('FUK'),('FCK'),('FUC'),('NIK'),('NIQ'),('ZOB'),('PED'),('NAZ'),
  ('ASS'),('DIK'),('DIC'),('CON'),('FDP'),('NTM'),('PIS'),('GAY'),('FAG'),('JEW'),('NEG'),('NGR'),('NIG'),
  ('CUM'),('TIT'),('VAG'),('ANL'),('ANU'),('COQ'),('SUC'),('PNE')
on conflict do nothing;

-- Aucun accès direct avec la clé publique : RLS activé, zéro policy.
alter table prouts          enable row level security;
alter table votes           enable row level security;
alter table reports         enable row level security;
alter table banned_initials enable row level security;

-- ─────────────────────────────────────────────────────────────────────────
--  STOCKAGE : bucket public "prouts" (lecture publique, dépôt limité)
-- ─────────────────────────────────────────────────────────────────────────

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('prouts', 'prouts', true, 300000, array['audio/mp4','audio/webm','audio/ogg','audio/wav','audio/mpeg','audio/aac','audio/x-m4a'])
on conflict (id) do update set public = true, file_size_limit = 300000, allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "prouts: lecture publique" on storage.objects;
create policy "prouts: lecture publique" on storage.objects
  for select using (bucket_id = 'prouts');

-- Dépôt : chemin "<device_id>/<nom>.<ext>" ; la fonction publish_prout vérifie ensuite
-- que le device_id du chemin est bien celui de l'appareil qui publie.
drop policy if exists "prouts: dépôt" on storage.objects;
create policy "prouts: dépôt" on storage.objects
  for insert with check (
    bucket_id = 'prouts'
    and (storage.foldername(name))[1] ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
    and array_length(storage.foldername(name), 1) = 1
  );
-- Pas de policy update. Suppression : Supabase interdit `delete from storage.objects` depuis le SQL
-- (trigger storage.protect_delete), donc le client efface le fichier via l'API Storage APRÈS que
-- delete_prout a retiré la ligne ; la policy n'autorise que les fichiers orphelins (sans ligne `prouts`).
drop policy if exists "prouts: suppression des orphelins" on storage.objects;
create policy "prouts: suppression des orphelins" on storage.objects
  for delete to anon, authenticated
  using (bucket_id = 'prouts' and not exists (select 1 from public.prouts p where p.path = storage.objects.name));

-- ─────────────────────────────────────────────────────────────────────────
--  API (fonctions security definer, exposées à la clé publique)
-- ─────────────────────────────────────────────────────────────────────────

-- Publier un prout déjà déposé dans le bucket. p_city (1.1) : ville approximative, facultative.
drop function if exists publish_prout(uuid, text, text, text, int, text, text);
create or replace function publish_prout(
  p_device uuid, p_initials text, p_country text, p_species text, p_jury int, p_path text, p_mime text, p_city text default null
) returns uuid
language plpgsql security definer set search_path = public as $$
declare v_id uuid; v_today int;
begin
  if p_initials !~ '^[A-Z]{3}$' then raise exception 'initiales invalides'; end if;
  if exists (select 1 from banned_initials where word = p_initials) then raise exception 'initiales refusées'; end if;
  if p_country !~ '^[A-Z]{2}$' then raise exception 'pays invalide'; end if;
  if p_path !~ ('^' || p_device::text || '/[A-Za-z0-9._-]+$') then raise exception 'chemin invalide'; end if;
  if not exists (select 1 from storage.objects where bucket_id = 'prouts' and name = p_path) then raise exception 'fichier absent'; end if;
  select count(*) into v_today from prouts where device_id = p_device and created_at > now() - interval '1 day';
  if v_today >= 20 then raise exception 'trop de prouts aujourd''hui'; end if;
  insert into prouts (device_id, initials, country, species, jury, path, mime, city)
  values (p_device, p_initials, p_country, left(coalesce(p_species, ''), 40), greatest(0, least(10000, coalesce(p_jury, 0))), p_path, left(coalesce(p_mime, 'audio/mp4'), 40), nullif(left(trim(coalesce(p_city, '')), 40), ''))
  returning id into v_id;
  return v_id;
end $$;

-- Classement : par pays (p_country) ou mondial (null). Moyenne bayésienne pour éviter
-- qu'un seul vote à 5 prenne la tête : (somme + 3×3) / (nb + 3).
drop function if exists top_prouts(uuid, text, int);
create function top_prouts(p_device uuid, p_country text default null, p_limit int default 50)
returns table (
  id uuid, initials text, country text, species text, city text, jury int, path text, mime text,
  votes int, avg numeric, my_stars int, mine boolean, created_at timestamptz
)
language sql security definer set search_path = public stable as $$
  select p.id, p.initials, p.country, p.species, p.city, p.jury, p.path, p.mime,
         p.votes_count,
         case when p.votes_count = 0 then 0 else round(p.votes_sum::numeric / p.votes_count, 1) end,
         (select v.stars from votes v where v.prout_id = p.id and v.device_id = p_device),
         p.device_id = p_device,
         p.created_at
  from prouts p
  where not p.hidden and p.approved and (p_country is null or p.country = p_country)  -- approved : validé à la main (1.3)
  order by (p.votes_sum + 9.0) / (p.votes_count + 3) desc, p.votes_count desc, p.created_at desc
  limit greatest(1, least(100, p_limit));
$$;

-- Voter (1 à 5 crottes) : un vote par appareil et par prout, modifiable.
create or replace function vote_prout(p_device uuid, p_prout uuid, p_stars int)
returns table (votes int, avg numeric)
language plpgsql security definer set search_path = public as $$
declare v_today int;
begin
  if p_stars not between 1 and 5 then raise exception 'note invalide'; end if;
  select count(*) into v_today from votes where device_id = p_device and created_at > now() - interval '1 day';
  if v_today >= 300 then raise exception 'trop de votes aujourd''hui'; end if;
  insert into votes (prout_id, device_id, stars) values (p_prout, p_device, p_stars)
  on conflict (prout_id, device_id) do update set stars = excluded.stars, created_at = now();
  update prouts p set
    votes_count = s.c, votes_sum = s.s
  from (select count(*) c, coalesce(sum(stars), 0) s from votes where prout_id = p_prout) s
  where p.id = p_prout;
  return query select p.votes_count, case when p.votes_count = 0 then 0 else round(p.votes_sum::numeric / p.votes_count, 1) end
               from prouts p where p.id = p_prout;
end $$;

-- Signaler : masqué automatiquement à partir de 3 signalements distincts.
create or replace function report_prout(p_device uuid, p_prout uuid, p_reason text default '')
returns void
language plpgsql security definer set search_path = public as $$
begin
  insert into reports (prout_id, device_id, reason) values (p_prout, p_device, left(coalesce(p_reason, ''), 200))
  on conflict do nothing;
  update prouts p set
    reports_count = r.c, hidden = p.hidden or r.c >= 3
  from (select count(*) c from reports where prout_id = p_prout) r
  where p.id = p_prout;
end $$;

-- Supprimer SON prout : retire la ligne et renvoie le chemin du fichier (null si ce n'est pas le sien),
-- le client efface ensuite le fichier via l'API Storage (policy « suppression des orphelins »).
drop function if exists delete_prout(uuid, uuid);
create function delete_prout(p_device uuid, p_prout uuid)
returns text
language plpgsql security definer set search_path = public as $$
declare v_path text;
begin
  delete from prouts where id = p_prout and device_id = p_device returning path into v_path;
  return v_path;
end $$;

grant execute on function publish_prout(uuid, text, text, text, int, text, text, text) to anon, authenticated;
grant execute on function top_prouts(uuid, text, int) to anon, authenticated;
grant execute on function vote_prout(uuid, uuid, int) to anon, authenticated;
grant execute on function report_prout(uuid, uuid, text) to anon, authenticated;
grant execute on function delete_prout(uuid, uuid) to anon, authenticated;

-- ═════════════════════════════════════════════════════════════════════════
--  GROUPES (1.2) : des potes, une galerie privée, des défis.
--  Un groupe se rejoint avec un code à 6 lettres. Dans un groupe chacun a un pseudo.
--  members.id (uuid public) identifie un membre côté client ; device_id reste secret.
-- ═════════════════════════════════════════════════════════════════════════

create table if not exists groups (
  id         uuid primary key default gen_random_uuid(),
  name       text not null check (char_length(name) between 1 and 24),
  code       text not null unique check (code ~ '^[A-Z]{6}$'),
  created_by uuid not null,
  created_at timestamptz not null default now()
);
create table if not exists members (
  id         uuid primary key default gen_random_uuid(),
  group_id   uuid not null references groups(id) on delete cascade,
  device_id  uuid not null,
  pseudo     text not null check (char_length(pseudo) between 1 and 12),
  joined_at  timestamptz not null default now(),
  unique (group_id, device_id),
  unique (group_id, pseudo)
);
create table if not exists group_prouts (
  id         uuid primary key default gen_random_uuid(),
  group_id   uuid not null references groups(id) on delete cascade,
  member_id  uuid not null references members(id) on delete cascade,  -- auteur
  path       text not null unique,
  mime       text not null default 'audio/mp4',
  species    text not null default '',
  jury       int  not null default 0,
  kind       text not null default 'libre' check (kind in ('libre', 'jour', 'imitation')),
  theme      text,            -- kind = 'jour' : le thème du jour
  target     text,            -- kind = 'imitation' : id du prout classique imité
  similarity int,             -- kind = 'imitation' : ressemblance 0-100 (calculée côté client)
  votes_count int not null default 0,
  votes_sum   int not null default 0,
  hidden     boolean not null default false,
  created_at timestamptz not null default now()
);
create index if not exists group_prouts_group_idx on group_prouts (group_id, created_at desc);
create table if not exists guesses (
  group_prout_id uuid not null references group_prouts(id) on delete cascade,
  member_id      uuid not null references members(id) on delete cascade,  -- qui devine
  guessed_member uuid not null references members(id) on delete cascade,
  correct        boolean not null,
  created_at     timestamptz not null default now(),
  primary key (group_prout_id, member_id)
);
create table if not exists group_votes (
  group_prout_id uuid not null references group_prouts(id) on delete cascade,
  member_id      uuid not null references members(id) on delete cascade,
  stars          int not null check (stars between 1 and 5),
  primary key (group_prout_id, member_id)
);
alter table groups       enable row level security;
alter table members      enable row level security;
alter table group_prouts enable row level security;
alter table guesses      enable row level security;
alter table group_votes  enable row level security;

-- membre courant (ou exception)
create or replace function _member(p_device uuid, p_group uuid) returns members
language sql security definer set search_path = public stable as $$
  select m.* from members m where m.group_id = p_group and m.device_id = p_device;
$$;

create or replace function create_group(p_device uuid, p_name text, p_pseudo text)
returns table (id uuid, name text, code text, pseudo text)
language plpgsql security definer set search_path = public as $$
declare v_code text; v_id uuid; v_pseudo text := left(trim(coalesce(p_pseudo, '')), 12); v_name text := left(trim(coalesce(p_name, '')), 24);
begin
  if char_length(v_pseudo) = 0 then raise exception 'pseudo vide'; end if;
  if exists (select 1 from banned_initials b where upper(v_pseudo) like '%' || b.word || '%') then raise exception 'pseudo refusé'; end if;
  if char_length(v_name) = 0 then raise exception 'nom vide'; end if;
  if (select count(*) from groups g where g.created_by = p_device and g.created_at > now() - interval '1 day') >= 5 then raise exception 'trop de groupes aujourd''hui'; end if;
  loop
    v_code := (select string_agg(substr('ABCDEFGHJKLMNPQRSTUVWXYZ', 1 + floor(random() * 24)::int, 1), '') from generate_series(1, 6));
    exit when not exists (select 1 from groups g where g.code = v_code);
  end loop;
  insert into groups (name, code, created_by) values (v_name, v_code, p_device) returning groups.id into v_id;
  insert into members (group_id, device_id, pseudo) values (v_id, p_device, v_pseudo);
  return query select v_id, v_name, v_code, v_pseudo;
end $$;

create or replace function join_group(p_device uuid, p_code text, p_pseudo text)
returns table (id uuid, name text, code text, pseudo text)
language plpgsql security definer set search_path = public as $$
declare g groups; v_pseudo text := left(trim(coalesce(p_pseudo, '')), 12);
begin
  select * into g from groups where groups.code = upper(trim(coalesce(p_code, '')));
  if g.id is null then raise exception 'code inconnu'; end if;
  if exists (select 1 from members m where m.group_id = g.id and m.device_id = p_device) then
    return query select g.id, g.name, g.code, m.pseudo from members m where m.group_id = g.id and m.device_id = p_device; return;
  end if;
  if char_length(v_pseudo) = 0 then raise exception 'pseudo vide'; end if;
  if exists (select 1 from banned_initials b where upper(v_pseudo) like '%' || b.word || '%') then raise exception 'pseudo refusé'; end if;
  if (select count(*) from members m where m.group_id = g.id) >= 30 then raise exception 'groupe complet'; end if;
  if exists (select 1 from members m where m.group_id = g.id and lower(m.pseudo) = lower(v_pseudo)) then raise exception 'pseudo déjà pris'; end if;
  insert into members (group_id, device_id, pseudo) values (g.id, p_device, v_pseudo);
  return query select g.id, g.name, g.code, v_pseudo;
end $$;

create or replace function leave_group(p_device uuid, p_group uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  delete from members where group_id = p_group and device_id = p_device;
  delete from groups g where g.id = p_group and not exists (select 1 from members m where m.group_id = g.id); -- dernier parti : le groupe disparaît
end $$;

create or replace function my_groups(p_device uuid)
returns table (id uuid, name text, code text, pseudo text, members int, prouts int, to_guess int)
language sql security definer set search_path = public stable as $$
  select g.id, g.name, g.code, me.pseudo,
         (select count(*)::int from members m where m.group_id = g.id),
         (select count(*)::int from group_prouts p where p.group_id = g.id and not p.hidden),
         (select count(*)::int from group_prouts p where p.group_id = g.id and not p.hidden and p.member_id <> me.id
            and not exists (select 1 from guesses q where q.group_prout_id = p.id and q.member_id = me.id))
  from groups g join members me on me.group_id = g.id and me.device_id = p_device
  order by g.created_at desc;
$$;

create or replace function group_members(p_device uuid, p_group uuid)
returns table (id uuid, pseudo text, me boolean, prouts int, correct int, guesses int)
language sql security definer set search_path = public stable as $$
  select m.id, m.pseudo, m.device_id = p_device,
         (select count(*)::int from group_prouts p where p.member_id = m.id and not p.hidden),
         (select count(*)::int from guesses q where q.member_id = m.id and q.correct),
         (select count(*)::int from guesses q where q.member_id = m.id)
  from members m
  where m.group_id = p_group and exists (select 1 from members x where x.group_id = p_group and x.device_id = p_device)
  order by 5 desc, 6 asc, m.joined_at;
$$;

-- Galerie : l'auteur n'est révélé que pour ses propres prouts ou ceux déjà devinés.
create or replace function group_gallery(p_device uuid, p_group uuid, p_limit int default 60)
returns table (
  id uuid, path text, mime text, species text, jury int, kind text, theme text, target text, similarity int,
  author_id uuid, author text, mine boolean, guessed uuid, guess_correct boolean,
  votes int, avg numeric, my_stars int, created_at timestamptz
)
language sql security definer set search_path = public stable as $$
  with me as (select m.id from members m where m.group_id = p_group and m.device_id = p_device)
  select p.id, p.path, p.mime, p.species, p.jury, p.kind, p.theme, p.target, p.similarity,
         case when p.member_id = me.id or q.member_id is not null then p.member_id end,
         case when p.member_id = me.id or q.member_id is not null then a.pseudo end,
         p.member_id = me.id,
         q.guessed_member, q.correct,
         p.votes_count, case when p.votes_count = 0 then 0 else round(p.votes_sum::numeric / p.votes_count, 1) end,
         (select v.stars from group_votes v where v.group_prout_id = p.id and v.member_id = me.id),
         p.created_at
  from group_prouts p
  cross join me
  join members a on a.id = p.member_id
  left join guesses q on q.group_prout_id = p.id and q.member_id = me.id
  where p.group_id = p_group and not p.hidden
  order by p.created_at desc
  limit greatest(1, least(200, p_limit));
$$;

create or replace function publish_group_prout(
  p_device uuid, p_group uuid, p_path text, p_mime text, p_species text, p_jury int,
  p_kind text default 'libre', p_theme text default null, p_target text default null, p_similarity int default null
) returns uuid
language plpgsql security definer set search_path = public as $$
declare me members; v_id uuid;
begin
  me := _member(p_device, p_group); if me.id is null then raise exception 'pas membre'; end if;
  if p_path !~ ('^' || p_device::text || '/[A-Za-z0-9._-]+$') then raise exception 'chemin invalide'; end if;
  if not exists (select 1 from storage.objects where bucket_id = 'prouts' and name = p_path) then raise exception 'fichier absent'; end if;
  if (select count(*) from group_prouts p where p.member_id = me.id and p.created_at > now() - interval '1 day') >= 30 then raise exception 'trop de prouts aujourd''hui'; end if;
  insert into group_prouts (group_id, member_id, path, mime, species, jury, kind, theme, target, similarity)
  values (p_group, me.id, p_path, left(coalesce(p_mime, 'audio/mp4'), 40), left(coalesce(p_species, ''), 40), greatest(0, least(10000, coalesce(p_jury, 0))),
          coalesce(p_kind, 'libre'), left(p_theme, 60), left(p_target, 20), case when p_similarity is null then null else greatest(0, least(100, p_similarity)) end)
  returning id into v_id;
  return v_id;
end $$;

-- Qui a pété ? Une seule tentative par prout ; renvoie la bonne réponse.
create or replace function guess_author(p_device uuid, p_group_prout uuid, p_member uuid)
returns table (correct boolean, author_id uuid, author text)
language plpgsql security definer set search_path = public as $$
declare p group_prouts; me members;
begin
  select * into p from group_prouts where id = p_group_prout; if p.id is null then raise exception 'prout inconnu'; end if;
  me := _member(p_device, p.group_id); if me.id is null then raise exception 'pas membre'; end if;
  if p.member_id = me.id then raise exception 'c''est ton prout'; end if;
  if exists (select 1 from guesses q where q.group_prout_id = p.id and q.member_id = me.id) then raise exception 'déjà deviné'; end if;
  insert into guesses (group_prout_id, member_id, guessed_member, correct) values (p.id, me.id, p_member, p_member = p.member_id);
  return query select p_member = p.member_id, p.member_id, a.pseudo from members a where a.id = p.member_id;
end $$;

create or replace function vote_group_prout(p_device uuid, p_group_prout uuid, p_stars int)
returns table (votes int, avg numeric)
language plpgsql security definer set search_path = public as $$
declare p group_prouts; me members;
begin
  if p_stars not between 1 and 5 then raise exception 'note invalide'; end if;
  select * into p from group_prouts where id = p_group_prout; if p.id is null then raise exception 'prout inconnu'; end if;
  me := _member(p_device, p.group_id); if me.id is null then raise exception 'pas membre'; end if;
  if p.member_id = me.id then raise exception 'on ne vote pas pour soi'; end if;
  insert into group_votes (group_prout_id, member_id, stars) values (p.id, me.id, p_stars)
  on conflict (group_prout_id, member_id) do update set stars = excluded.stars;
  update group_prouts g set votes_count = s.c, votes_sum = s.s
  from (select count(*) c, coalesce(sum(stars), 0) s from group_votes where group_prout_id = p.id) s where g.id = p.id;
  return query select g.votes_count, case when g.votes_count = 0 then 0 else round(g.votes_sum::numeric / g.votes_count, 1) end from group_prouts g where g.id = p.id;
end $$;

-- Retirer son prout du groupe (renvoie le chemin pour effacer le fichier côté client) ;
-- signaler un prout du groupe (masqué immédiatement : entre potes, on ne discute pas).
create or replace function delete_group_prout(p_device uuid, p_group_prout uuid) returns text
language plpgsql security definer set search_path = public as $$
declare v_path text;
begin
  delete from group_prouts p using members m where p.id = p_group_prout and m.id = p.member_id and m.device_id = p_device returning p.path into v_path;
  return v_path;
end $$;
create or replace function report_group_prout(p_device uuid, p_group_prout uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  update group_prouts p set hidden = true
  where p.id = p_group_prout and exists (select 1 from members m where m.group_id = p.group_id and m.device_id = p_device);
end $$;

-- la policy « suppression des orphelins » couvre aussi les fichiers de groupe
drop policy if exists "prouts: suppression des orphelins" on storage.objects;
create policy "prouts: suppression des orphelins" on storage.objects
  for delete to anon, authenticated
  using (bucket_id = 'prouts'
         and not exists (select 1 from public.prouts p where p.path = storage.objects.name)
         and not exists (select 1 from public.group_prouts g where g.path = storage.objects.name));

grant execute on function create_group(uuid, text, text) to anon, authenticated;
grant execute on function join_group(uuid, text, text) to anon, authenticated;
grant execute on function leave_group(uuid, uuid) to anon, authenticated;
grant execute on function my_groups(uuid) to anon, authenticated;
grant execute on function group_members(uuid, uuid) to anon, authenticated;
grant execute on function group_gallery(uuid, uuid, int) to anon, authenticated;
grant execute on function publish_group_prout(uuid, uuid, text, text, text, int, text, text, text, int) to anon, authenticated;
grant execute on function guess_author(uuid, uuid, uuid) to anon, authenticated;
grant execute on function vote_group_prout(uuid, uuid, int) to anon, authenticated;
grant execute on function delete_group_prout(uuid, uuid) to anon, authenticated;
grant execute on function report_group_prout(uuid, uuid) to anon, authenticated;
revoke execute on function _member(uuid, uuid) from public, anon, authenticated;

-- ═════════════════════════════════════════════════════════════════════════
--  VRAIS PROUTS (1.3) : validation avant publication + page d'admin + pionniers
--  Un prout publié est invisible (approved = false) tant que l'admin ne l'a pas écouté.
--  L'admin s'identifie avec un jeton (uuid) stocké dans `admins`, JAMAIS dans ce fichier
--  (dépôt public) : à insérer une fois à la main depuis le dashboard :
--      insert into admins (token, label) values ('<uuid généré>', 'Noa');
--  La page docs/admin.html (GitHub Pages) demande ce jeton et appelle admin_queue / admin_decide.
-- ═════════════════════════════════════════════════════════════════════════

create table if not exists admins (
  token      uuid primary key,
  label      text not null default '',
  created_at timestamptz not null default now()
);
alter table admins enable row level security;

-- Les 1000 premiers appareils (mission « Pionnier ») : on retient l'ordre d'arrivée.
create table if not exists pioneers (
  device_id  uuid primary key,
  created_at timestamptz not null default now()
);
alter table pioneers enable row level security;

-- Mes prouts en ligne : état de validation, pour l'onglet MOI (EN VALIDATION / EN LIGNE / REFUSÉ)
create or replace function my_prouts(p_device uuid)
returns table (id uuid, approved boolean, hidden boolean, votes int, avg numeric)
language sql security definer set search_path = public stable as $$
  select p.id, p.approved, p.hidden, p.votes_count,
         case when p.votes_count = 0 then 0 else round(p.votes_sum::numeric / p.votes_count, 1) end
  from prouts p where p.device_id = p_device;
$$;

-- Rang de pionnier (1 = premier appareil) ; idempotent, le rang ne change jamais.
create or replace function claim_pioneer(p_device uuid) returns int
language plpgsql security definer set search_path = public as $$
declare v_rank int;
begin
  insert into pioneers (device_id) values (p_device) on conflict do nothing;
  select count(*) into v_rank from pioneers where created_at <= (select created_at from pioneers where device_id = p_device);
  return v_rank;
end $$;

-- Admin : la file (prouts à valider, puis prouts signalés), 200 max.
create or replace function admin_queue(p_token uuid)
returns table (id uuid, initials text, country text, city text, species text, jury int, path text, mime text,
               votes int, reports int, approved boolean, hidden boolean, created_at timestamptz)
language sql security definer set search_path = public stable as $$
  select p.id, p.initials, p.country, p.city, p.species, p.jury, p.path, p.mime,
         p.votes_count, p.reports_count, p.approved, p.hidden, p.created_at
  from prouts p
  where exists (select 1 from admins a where a.token = p_token)
    and ((not p.approved and not p.hidden) or p.reports_count > 0)
  order by p.approved, p.created_at
  limit 200;
$$;

-- Admin : décider. 'ok' = publié (signalements effacés), 'hide' = masqué (gardé en base),
-- 'delete' = supprimé (renvoie le chemin du fichier, que la page efface ensuite via l'API Storage).
create or replace function admin_decide(p_token uuid, p_prout uuid, p_action text) returns text
language plpgsql security definer set search_path = public as $$
declare v_path text;
begin
  if not exists (select 1 from admins a where a.token = p_token) then raise exception 'jeton invalide'; end if;
  if p_action = 'ok' then
    update prouts set approved = true, hidden = false, reports_count = 0 where id = p_prout;
    delete from reports where prout_id = p_prout;
  elsif p_action = 'hide' then
    update prouts set hidden = true where id = p_prout;
  elsif p_action = 'delete' then
    delete from prouts where id = p_prout returning path into v_path;
    return v_path;
  else
    raise exception 'action inconnue';
  end if;
  return null;
end $$;

-- Admin : quelques compteurs pour l'en-tête de la page.
create or replace function admin_stats(p_token uuid) returns json
language sql security definer set search_path = public stable as $$
  select case when exists (select 1 from admins a where a.token = p_token) then json_build_object(
    'pending',  (select count(*) from prouts where not approved and not hidden),
    'reported', (select count(*) from prouts where reports_count > 0),
    'online',   (select count(*) from prouts where approved and not hidden),
    'hidden',   (select count(*) from prouts where hidden),
    'pioneers', (select count(*) from pioneers),
    'groups',   (select count(*) from groups)
  ) else null end;
$$;

grant execute on function my_prouts(uuid) to anon, authenticated;
grant execute on function claim_pioneer(uuid) to anon, authenticated;
grant execute on function admin_queue(uuid) to anon, authenticated;
grant execute on function admin_decide(uuid, uuid, text) to anon, authenticated;
grant execute on function admin_stats(uuid) to anon, authenticated;

-- ═════════════════════════════════════════════════════════════════════════
--  MONDE (1.3) : tenir la charge, se nettoyer seul, se surveiller.
-- ═════════════════════════════════════════════════════════════════════════

-- Classement : la moyenne bayésienne devient une colonne calculée et indexée, par pays et pour le monde,
-- pour que top_prouts reste un simple parcours d'index quand il y aura des centaines de milliers de prouts.
alter table prouts add column if not exists rank_score numeric generated always as ((votes_sum + 9.0) / (votes_count + 3)) stored;
create index if not exists prouts_rank_country_idx on prouts (country, rank_score desc, votes_count desc, created_at desc) where approved and not hidden;
create index if not exists prouts_rank_world_idx on prouts (rank_score desc, votes_count desc, created_at desc) where approved and not hidden;
-- Limites anti-abus (20 prouts et 300 votes par jour et par appareil) et « mes prouts » : recherche par appareil.
create index if not exists prouts_device_idx on prouts (device_id, created_at desc);
create index if not exists votes_device_idx on votes (device_id, created_at desc);

drop function if exists top_prouts(uuid, text, int);
create function top_prouts(p_device uuid, p_country text default null, p_limit int default 50)
returns table (
  id uuid, initials text, country text, species text, city text, jury int, path text, mime text,
  votes int, avg numeric, my_stars int, mine boolean, created_at timestamptz
)
language sql security definer set search_path = public stable as $$
  select p.id, p.initials, p.country, p.species, p.city, p.jury, p.path, p.mime,
         p.votes_count,
         case when p.votes_count = 0 then 0 else round(p.votes_sum::numeric / p.votes_count, 1) end,
         (select v.stars from votes v where v.prout_id = p.id and v.device_id = p_device),
         p.device_id = p_device,
         p.created_at
  from prouts p
  where p.approved and not p.hidden and (p_country is null or p.country = p_country)
  order by p.rank_score desc, p.votes_count desc, p.created_at desc
  limit greatest(1, least(100, p_limit));
$$;
grant execute on function top_prouts(uuid, text, int) to anon, authenticated;

-- Chiffres publics (page vitrine, communication) : rien de personnel.
create or replace function public_stats() returns json
language sql security definer set search_path = public stable as $$
  select json_build_object(
    'prouts',    (select count(*) from prouts where approved and not hidden),
    'countries', (select count(distinct country) from prouts where approved and not hidden),
    'votes',     (select coalesce(sum(votes_count), 0) from prouts where approved and not hidden),
    'players',   (select count(*) from pioneers)
  );
$$;
grant execute on function public_stats() to anon, authenticated;

-- Ménage, appelé par le robot (scripts/moderate.mjs) avec le jeton admin.
-- 1) Prouts masqués depuis plus de 30 jours : supprimés. Renvoie les chemins pour effacer les fichiers.
create or replace function admin_purge(p_token uuid) returns setof text
language plpgsql security definer set search_path = public as $$
begin
  if not exists (select 1 from admins a where a.token = p_token) then raise exception 'jeton invalide'; end if;
  return query delete from prouts where hidden and created_at < now() - interval '30 days' returning path;
  return query delete from group_prouts where hidden and created_at < now() - interval '30 days' returning path;
end $$;
-- 2) Fichiers orphelins : déposés dans le bucket mais jamais publiés (ou dont la ligne a disparu), vieux d'un jour.
--    La policy « suppression des orphelins » autorise ensuite leur effacement par l'API Storage.
create or replace function admin_orphans(p_token uuid, p_limit int default 200) returns setof text
language sql security definer set search_path = public stable as $$
  select o.name from storage.objects o
  where exists (select 1 from admins a where a.token = p_token)
    and o.bucket_id = 'prouts' and o.created_at < now() - interval '1 day'
    and not exists (select 1 from prouts p where p.path = o.name)
    and not exists (select 1 from group_prouts g where g.path = o.name)
  order by o.created_at
  limit greatest(1, least(1000, p_limit));
$$;
-- 3) Compteurs : ajoute le poids de la base et du stockage (limites de l'offre gratuite) et la répartition par pays.
create or replace function admin_stats(p_token uuid) returns json
language sql security definer set search_path = public stable as $$
  select case when exists (select 1 from admins a where a.token = p_token) then json_build_object(
    'pending',  (select count(*) from prouts where not approved and not hidden),
    'reported', (select count(*) from prouts where reports_count > 0),
    'online',   (select count(*) from prouts where approved and not hidden),
    'hidden',   (select count(*) from prouts where hidden),
    'pioneers', (select count(*) from pioneers),
    'groups',   (select count(*) from groups),
    'group_prouts', (select count(*) from group_prouts),
    'votes',    (select count(*) from votes),
    'countries', (select count(distinct country) from prouts where approved and not hidden),
    'top_countries', (select coalesce(json_agg(t), '[]'::json) from (select country, count(*) as n from prouts where approved and not hidden group by country order by count(*) desc limit 8) t),
    'new_24h',  (select count(*) from prouts where created_at > now() - interval '1 day'),
    'db_bytes', pg_database_size(current_database()),
    'storage_bytes', (select coalesce(sum((o.metadata->>'size')::bigint), 0) from storage.objects o where o.bucket_id = 'prouts'),
    'storage_files', (select count(*) from storage.objects o where o.bucket_id = 'prouts')
  ) else null end;
$$;
grant execute on function admin_purge(uuid) to anon, authenticated;
grant execute on function admin_orphans(uuid, int) to anon, authenticated;
grant execute on function admin_stats(uuid) to anon, authenticated;

-- ═════════════════════════════════════════════════════════════════════════
--  NOMS LIBRES (1.3) : le joueur choisit son nom (2 à 12 caractères) au lieu de 3 initiales.
--  La colonne garde son nom « initials » (les apps 1.0 à 1.2 l'envoient et la lisent sous ce nom).
--  Filtre : banned_initials = noms entiers interdits ; banned_words = morceaux interdits n'importe où dans le nom.
--  La comparaison se fait sans accents, sans chiffres « déguisés » (0→O, 1→I, 3→E, 4→A, 5→S, @→A, $→S) et sans ponctuation.
-- ═════════════════════════════════════════════════════════════════════════
alter table prouts drop constraint if exists prouts_initials_check;
alter table prouts drop constraint if exists prouts_name_check;
alter table prouts add constraint prouts_name_check check (char_length(initials) between 2 and 12);

create table if not exists banned_words (word text primary key);
alter table banned_words enable row level security;
insert into banned_words (word) values
  ('PUTE'),('PUTAIN'),('PUTA'),('PUTO'),('SALOP'),('CONNARD'),('CONNASSE'),('ENCULE'),('NIQUER'),('NIQUETA'),('COUILLE'),('CHATTE'),('BAISE'),
  ('PEDOPHILE'),('VIOLEUR'),('NAZI'),('HITLER'),('NEGRE'),('NEGRO'),('BOUGNOUL'),('YOUPIN'),('BICOT'),('TAPETTE'),('TARLOUZE'),('GOUINE'),
  ('SUCEUR'),('SUCEUSE'),('BRANLEUR'),('MERDE'),('SEXE'),('FUCK'),('BULLSHIT'),('BITCH'),('CUNT'),('NIGGER'),('NIGGA'),('FAGGOT'),('WHORE'),
  ('SLUT'),('PUSSY'),('PENIS'),('VAGIN'),('PORN'),('RAPIST'),('MIERDA'),('CABRON'),('JODER'),('MARICON'),('ZORRA'),('PENDEJO'),('DAESH')
on conflict do nothing;
insert into banned_initials (word) values ('SHIT'),('DICK'),('COCK'),('RAPE'),('VIOL'),('BITE'),('NIQUE'),('PEDE'),('ANAL'),('ANUS'),('CACA'),('PIPI')
on conflict do nothing;

create or replace function _name_refused(p_name text) returns boolean
language sql security definer set search_path = public stable as $$
  with l as (select regexp_replace(translate(upper(coalesce(p_name, '')), 'ÀÂÄÁÃÅÇÉÈÊËÍÌÎÏÑÓÒÔÖÕÚÙÛÜÝ01345@$', 'AAAAAACEEEEIIIINOOOOOUUUUYOIEASAS'), '[^A-Z]', '', 'g') as letters)
  select exists (select 1 from banned_initials b, l where b.word = l.letters)
      or exists (select 1 from banned_words w, l where l.letters like '%' || w.word || '%');
$$;
revoke execute on function _name_refused(text) from public, anon, authenticated;

-- L'app demande « ce nom passe-t-il ? » avant d'enregistrer le prout, pour ne pas découvrir le refus au moment de publier.
create or replace function name_ok(p_name text) returns boolean
language sql security definer set search_path = public stable as $$
  select upper(trim(coalesce(p_name, ''))) ~ '^[[:alnum:] ._-]{2,12}$' and upper(coalesce(p_name, '')) ~ '[[:alnum:]]' and not _name_refused(p_name);
$$;
grant execute on function name_ok(text) to anon, authenticated;

create or replace function publish_prout(
  p_device uuid, p_initials text, p_country text, p_species text, p_jury int, p_path text, p_mime text, p_city text default null
) returns uuid
language plpgsql security definer set search_path = public as $$
declare v_id uuid; v_today int; v_name text := upper(regexp_replace(trim(coalesce(p_initials, '')), '\s+', ' ', 'g'));
begin
  if v_name !~ '^[[:alnum:] ._-]{2,12}$' or v_name !~ '[[:alnum:]]' then raise exception 'nom invalide'; end if;
  if _name_refused(v_name) then raise exception 'nom refusé'; end if;
  if p_country !~ '^[A-Z]{2}$' then raise exception 'pays invalide'; end if;
  if p_path !~ ('^' || p_device::text || '/[A-Za-z0-9._-]+$') then raise exception 'chemin invalide'; end if;
  if not exists (select 1 from storage.objects where bucket_id = 'prouts' and name = p_path) then raise exception 'fichier absent'; end if;
  select count(*) into v_today from prouts where device_id = p_device and created_at > now() - interval '1 day';
  if v_today >= 20 then raise exception 'trop de prouts aujourd''hui'; end if;
  insert into prouts (device_id, initials, country, species, jury, path, mime, city)
  values (p_device, v_name, p_country, left(coalesce(p_species, ''), 40), greatest(0, least(10000, coalesce(p_jury, 0))), p_path, left(coalesce(p_mime, 'audio/mp4'), 40), nullif(left(trim(coalesce(p_city, '')), 40), ''))
  returning id into v_id;
  return v_id;
end $$;
grant execute on function publish_prout(uuid, text, text, text, int, text, text, text) to anon, authenticated;

-- Pseudos de groupe : même filtre (l'ancien refusait « Connor » ou « Cassandra » parce qu'ils contenaient 3 lettres interdites).
create or replace function create_group(p_device uuid, p_name text, p_pseudo text)
returns table (id uuid, name text, code text, pseudo text)
language plpgsql security definer set search_path = public as $$
declare v_code text; v_id uuid; v_pseudo text := left(trim(coalesce(p_pseudo, '')), 12); v_name text := left(trim(coalesce(p_name, '')), 24);
begin
  if char_length(v_pseudo) = 0 then raise exception 'pseudo vide'; end if;
  if _name_refused(v_pseudo) then raise exception 'pseudo refusé'; end if;
  if char_length(v_name) = 0 then raise exception 'nom vide'; end if;
  if _name_refused(v_name) then raise exception 'nom refusé'; end if;
  if (select count(*) from groups g where g.created_by = p_device and g.created_at > now() - interval '1 day') >= 5 then raise exception 'trop de groupes aujourd''hui'; end if;
  loop
    v_code := (select string_agg(substr('ABCDEFGHJKLMNPQRSTUVWXYZ', 1 + floor(random() * 24)::int, 1), '') from generate_series(1, 6));
    exit when not exists (select 1 from groups g where g.code = v_code);
  end loop;
  insert into groups (name, code, created_by) values (v_name, v_code, p_device) returning groups.id into v_id;
  insert into members (group_id, device_id, pseudo) values (v_id, p_device, v_pseudo);
  return query select v_id, v_name, v_code, v_pseudo;
end $$;

create or replace function join_group(p_device uuid, p_code text, p_pseudo text)
returns table (id uuid, name text, code text, pseudo text)
language plpgsql security definer set search_path = public as $$
declare g groups; v_pseudo text := left(trim(coalesce(p_pseudo, '')), 12);
begin
  select * into g from groups where groups.code = upper(trim(coalesce(p_code, '')));
  if g.id is null then raise exception 'code inconnu'; end if;
  if exists (select 1 from members m where m.group_id = g.id and m.device_id = p_device) then
    return query select g.id, g.name, g.code, m.pseudo from members m where m.group_id = g.id and m.device_id = p_device; return;
  end if;
  if char_length(v_pseudo) = 0 then raise exception 'pseudo vide'; end if;
  if _name_refused(v_pseudo) then raise exception 'pseudo refusé'; end if;
  if (select count(*) from members m where m.group_id = g.id) >= 30 then raise exception 'groupe complet'; end if;
  if exists (select 1 from members m where m.group_id = g.id and lower(m.pseudo) = lower(v_pseudo)) then raise exception 'pseudo déjà pris'; end if;
  insert into members (group_id, device_id, pseudo) values (g.id, p_device, v_pseudo);
  return query select g.id, g.name, g.code, v_pseudo;
end $$;

-- ═════════════════════════════════════════════════════════════════════════
--  NOM DU PROUT (1.3, build 11) : le joueur baptise son prout (propositions de l'app, ou texte libre).
--  Facultatif, 2 à 24 caractères (lettres de tout alphabet, chiffres, espace et . , ! ? ' ’ : _ -), stocké en
--  majuscules, passé au même filtre que les noms (_name_refused). Les apps 1.0 à 1.2 n'envoient pas de titre.
--  Les fonctions qui changent de signature ou de colonnes renvoyées sont supprimées puis recréées.
-- ═════════════════════════════════════════════════════════════════════════
alter table prouts add column if not exists title text;
alter table group_prouts add column if not exists title text;

-- Titre nettoyé (null s'il est vide) ; lève une erreur s'il est invalide ou refusé.
create or replace function _title_clean(p_title text) returns text
language plpgsql security definer set search_path = public stable as $$
declare v text := upper(regexp_replace(trim(coalesce(p_title, '')), '\s+', ' ', 'g'));
begin
  if v = '' then return null; end if;
  if char_length(v) < 2 or char_length(v) > 24 or v !~ '^[[:alnum:] .,!?''’:_-]+$' or v !~ '[[:alnum:]]' then raise exception 'titre invalide'; end if;
  if _name_refused(v) then raise exception 'titre refusé'; end if;
  return v;
end $$;
revoke execute on function _title_clean(text) from public, anon, authenticated;

-- L'app demande « ce titre passe-t-il ? » avant d'enregistrer le prout.
create or replace function title_ok(p_title text) returns boolean
language plpgsql security definer set search_path = public stable as $$
begin
  perform _title_clean(p_title); return true;
exception when others then return false;
end $$;
grant execute on function title_ok(text) to anon, authenticated;

drop function if exists publish_prout(uuid, text, text, text, int, text, text, text);
create or replace function publish_prout(
  p_device uuid, p_initials text, p_country text, p_species text, p_jury int, p_path text, p_mime text, p_city text default null, p_title text default null
) returns uuid
language plpgsql security definer set search_path = public as $$
declare v_id uuid; v_today int; v_name text := upper(regexp_replace(trim(coalesce(p_initials, '')), '\s+', ' ', 'g')); v_title text := _title_clean(p_title);
begin
  if v_name !~ '^[[:alnum:] ._-]{2,12}$' or v_name !~ '[[:alnum:]]' then raise exception 'nom invalide'; end if;
  if _name_refused(v_name) then raise exception 'nom refusé'; end if;
  if p_country !~ '^[A-Z]{2}$' then raise exception 'pays invalide'; end if;
  if p_path !~ ('^' || p_device::text || '/[A-Za-z0-9._-]+$') then raise exception 'chemin invalide'; end if;
  if not exists (select 1 from storage.objects where bucket_id = 'prouts' and name = p_path) then raise exception 'fichier absent'; end if;
  select count(*) into v_today from prouts where device_id = p_device and created_at > now() - interval '1 day';
  if v_today >= 20 then raise exception 'trop de prouts aujourd''hui'; end if;
  insert into prouts (device_id, initials, country, species, jury, path, mime, city, title)
  values (p_device, v_name, p_country, left(coalesce(p_species, ''), 40), greatest(0, least(10000, coalesce(p_jury, 0))), p_path, left(coalesce(p_mime, 'audio/mp4'), 40), nullif(left(trim(coalesce(p_city, '')), 40), ''), v_title)
  returning id into v_id;
  return v_id;
end $$;
grant execute on function publish_prout(uuid, text, text, text, int, text, text, text, text) to anon, authenticated;

drop function if exists top_prouts(uuid, text, int);
create function top_prouts(p_device uuid, p_country text default null, p_limit int default 50)
returns table (
  id uuid, initials text, country text, species text, city text, jury int, path text, mime text,
  votes int, avg numeric, my_stars int, mine boolean, created_at timestamptz, title text
)
language sql security definer set search_path = public stable as $$
  select p.id, p.initials, p.country, p.species, p.city, p.jury, p.path, p.mime,
         p.votes_count,
         case when p.votes_count = 0 then 0 else round(p.votes_sum::numeric / p.votes_count, 1) end,
         (select v.stars from votes v where v.prout_id = p.id and v.device_id = p_device),
         p.device_id = p_device,
         p.created_at, p.title
  from prouts p
  where p.approved and not p.hidden and (p_country is null or p.country = p_country)
  order by p.rank_score desc, p.votes_count desc, p.created_at desc
  limit greatest(1, least(100, p_limit));
$$;
grant execute on function top_prouts(uuid, text, int) to anon, authenticated;

drop function if exists admin_queue(uuid);
create function admin_queue(p_token uuid)
returns table (id uuid, initials text, country text, city text, species text, jury int, path text, mime text,
               votes int, reports int, approved boolean, hidden boolean, created_at timestamptz, title text)
language sql security definer set search_path = public stable as $$
  select p.id, p.initials, p.country, p.city, p.species, p.jury, p.path, p.mime,
         p.votes_count, p.reports_count, p.approved, p.hidden, p.created_at, p.title
  from prouts p
  where exists (select 1 from admins a where a.token = p_token)
    and ((not p.approved and not p.hidden) or p.reports_count > 0)
  order by p.approved, p.created_at
  limit 200;
$$;
grant execute on function admin_queue(uuid) to anon, authenticated;

drop function if exists publish_group_prout(uuid, uuid, text, text, text, int, text, text, text, int);
create or replace function publish_group_prout(
  p_device uuid, p_group uuid, p_path text, p_mime text, p_species text, p_jury int,
  p_kind text default 'libre', p_theme text default null, p_target text default null, p_similarity int default null, p_title text default null
) returns uuid
language plpgsql security definer set search_path = public as $$
declare me members; v_id uuid; v_title text := _title_clean(p_title);
begin
  me := _member(p_device, p_group); if me.id is null then raise exception 'pas membre'; end if;
  if p_path !~ ('^' || p_device::text || '/[A-Za-z0-9._-]+$') then raise exception 'chemin invalide'; end if;
  if not exists (select 1 from storage.objects where bucket_id = 'prouts' and name = p_path) then raise exception 'fichier absent'; end if;
  if (select count(*) from group_prouts p where p.member_id = me.id and p.created_at > now() - interval '1 day') >= 30 then raise exception 'trop de prouts aujourd''hui'; end if;
  insert into group_prouts (group_id, member_id, path, mime, species, jury, kind, theme, target, similarity, title)
  values (p_group, me.id, p_path, left(coalesce(p_mime, 'audio/mp4'), 40), left(coalesce(p_species, ''), 40), greatest(0, least(10000, coalesce(p_jury, 0))),
          coalesce(p_kind, 'libre'), left(p_theme, 60), left(p_target, 20), case when p_similarity is null then null else greatest(0, least(100, p_similarity)) end, v_title)
  returning id into v_id;
  return v_id;
end $$;
grant execute on function publish_group_prout(uuid, uuid, text, text, text, int, text, text, text, int, text) to anon, authenticated;

drop function if exists group_gallery(uuid, uuid, int);
create function group_gallery(p_device uuid, p_group uuid, p_limit int default 60)
returns table (
  id uuid, path text, mime text, species text, jury int, kind text, theme text, target text, similarity int,
  author_id uuid, author text, mine boolean, guessed uuid, guess_correct boolean,
  votes int, avg numeric, my_stars int, created_at timestamptz, title text
)
language sql security definer set search_path = public stable as $$
  with me as (select m.id from members m where m.group_id = p_group and m.device_id = p_device)
  select p.id, p.path, p.mime, p.species, p.jury, p.kind, p.theme, p.target, p.similarity,
         case when p.member_id = me.id or q.member_id is not null then p.member_id end,
         case when p.member_id = me.id or q.member_id is not null then a.pseudo end,
         p.member_id = me.id,
         q.guessed_member, q.correct,
         p.votes_count, case when p.votes_count = 0 then 0 else round(p.votes_sum::numeric / p.votes_count, 1) end,
         (select v.stars from group_votes v where v.group_prout_id = p.id and v.member_id = me.id),
         p.created_at, p.title
  from group_prouts p
  cross join me
  join members a on a.id = p.member_id
  left join guesses q on q.group_prout_id = p.id and q.member_id = me.id
  where p.group_id = p_group and not p.hidden
  order by p.created_at desc
  limit greatest(1, least(200, p_limit));
$$;
grant execute on function group_gallery(uuid, uuid, int) to anon, authenticated;

-- ═════════════════════════════════════════════════════════════════════════
--  PUBLICATION IMMÉDIATE (28/11/2026, décision de Noa : « il faut qu'ils se mettent automatiquement, moi je ne vois
--  que les signalés »). Un prout publié est en ligne tout de suite (approved = true par défaut). Le robot repasse
--  APRÈS : il réécoute les prouts pas encore contrôlés (checked_at null) et masque les voix et les enregistrements
--  vides ; le reste est seulement marqué comme vu. La file de la page d'admin ne contient donc plus que les prouts
--  signalés (et d'éventuels anciens prouts jamais validés).
-- ═════════════════════════════════════════════════════════════════════════
alter table prouts alter column approved set default true;
alter table prouts add column if not exists checked_at timestamptz;
update prouts set checked_at = created_at where checked_at is null and created_at < '2026-11-28';
create index if not exists prouts_unchecked_idx on prouts (created_at) where checked_at is null and not hidden;

-- Pour le robot : les prouts en ligne qu'il n'a pas encore réécoutés.
create or replace function admin_unchecked(p_token uuid, p_limit int default 50)
returns table (id uuid, path text, mime text, jury int, created_at timestamptz)
language sql security definer set search_path = public stable as $$
  select p.id, p.path, p.mime, p.jury, p.created_at
  from prouts p
  where exists (select 1 from admins a where a.token = p_token)
    and p.checked_at is null and not p.hidden
  order by p.created_at
  limit greatest(1, least(200, p_limit));
$$;
grant execute on function admin_unchecked(uuid, int) to anon, authenticated;

-- Décider : 'ok' = remis en ligne (signalements effacés), 'hide' = masqué, 'seen' = réécouté par le robot, rien à dire
-- (ne touche ni à la visibilité ni aux signalements), 'delete' = supprimé (renvoie le chemin du fichier).
create or replace function admin_decide(p_token uuid, p_prout uuid, p_action text) returns text
language plpgsql security definer set search_path = public as $$
declare v_path text;
begin
  if not exists (select 1 from admins a where a.token = p_token) then raise exception 'jeton invalide'; end if;
  if p_action = 'ok' then
    update prouts set approved = true, hidden = false, reports_count = 0, checked_at = coalesce(checked_at, now()) where id = p_prout;
    delete from reports where prout_id = p_prout;
  elsif p_action = 'hide' then
    update prouts set hidden = true, checked_at = coalesce(checked_at, now()) where id = p_prout;
  elsif p_action = 'seen' then
    update prouts set checked_at = now() where id = p_prout and checked_at is null;
  elsif p_action = 'delete' then
    delete from prouts where id = p_prout returning path into v_path;
    return v_path;
  else
    raise exception 'action inconnue';
  end if;
  return null;
end $$;

-- ─────────────────────────────────────────────────────────────────────────
--  MODÉRATION (à la main, depuis le dashboard ; sinon docs/admin.html)
-- ─────────────────────────────────────────────────────────────────────────
--  File d'attente :          select id, initials, country, species, created_at from prouts where not approved and not hidden order by created_at;
--  Valider :                 update prouts set approved = true where id = '<uuid>';
--  Voir les signalements :   select p.initials, p.country, p.reports_count, r.* from reports r join prouts p on p.id = r.prout_id order by r.created_at desc;
--  Masquer un prout :        update prouts set hidden = true where id = '<uuid>';
--  Réhabiliter :             update prouts set hidden = false, reports_count = 0 where id = '<uuid>'; delete from reports where prout_id = '<uuid>';
--  Bannir des initiales :    insert into banned_initials values ('XXX');

-- ═════════════════════════════════════════════════════════════════════════
--  SÉCURITÉ (03/12/2026, audit) : quatre défauts corrigés ici, sans rien casser pour les apps 1.0 à 1.4.
--
--  A. L'identifiant d'appareil (le « mot de passe » d'un joueur) était lisible par tout le monde : il servait de
--     nom de dossier, et top_prouts renvoyait le chemin. Désormais les apps rangent leurs fichiers dans un dossier
--     dérivé (_pub = empreinte SHA-256 de l'identifiant, au format uuid, impossible à inverser). Les anciens chemins
--     restent acceptés ; top_prouts ne les montre plus qu'à leur auteur tant que le robot ne les a pas déplacés
--     (admin_legacy / admin_repath). rotate_device donne un identifiant neuf à un téléphone déjà exposé.
--  B. La règle « suppression des orphelins » laissait n'importe qui effacer n'importe quel fichier : dans une policy,
--     la sous-requête sur `prouts` passe par la RLS de `prouts`, qui ne montre rien à la clé publique, donc tout
--     fichier paraissait orphelin. Le test passe maintenant par _file_used (security definer). Même cause pour la
--     liste du bucket, qui était ouverte : on ne peut plus lister que les fichiers orphelins.
--  C. Votes et signalements ne comptent que pour un appareil connu depuis un moment (`devices`) ; on ne vote plus
--     pour son propre prout ; trois signalements doivent venir de trois adresses différentes.
--  D. Quotas par adresse internet (empreinte salée, gardée deux jours : ip_log).
-- ═════════════════════════════════════════════════════════════════════════

-- ---------- A. dossiers neutres ----------
create or replace function _pub(p_device uuid) returns text
language sql immutable set search_path = public as $$
  select regexp_replace(encode(sha256(convert_to(p_device::text, 'UTF8')), 'hex'), '^(.{8})(.{4})(.{4})(.{4})(.{12}).*$', '\1-\2-\3-\4-\5');
$$;
revoke execute on function _pub(uuid) from public, anon, authenticated;

-- le chemin d'un dépôt : "<dossier neutre>/<nom>" (apps à jour) ou "<identifiant>/<nom>" (apps 1.0 à 1.4)
create or replace function _path_ok(p_device uuid, p_path text) returns boolean
language sql immutable set search_path = public as $$
  select p_path ~ ('^(' || _pub(p_device) || '|' || p_device::text || ')/[A-Za-z0-9._-]+$');
$$;
revoke execute on function _path_ok(uuid, text) from public, anon, authenticated;

-- ---------- B. stockage : plus de liste, suppression des seuls orphelins, 300 Ko par fichier ----------
-- 300 Ko (au lieu de 400) : un prout de 6 s pèse au plus 265 Ko (WAV mono 22 kHz, le plus gros format produit par l'app).
update storage.buckets set file_size_limit = 300000 where id = 'prouts';
-- second contrôle, au moment de publier : le fichier existe, c'est de l'audio, et il ne dépasse pas la limite
create or replace function _file_ok(p_path text) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from storage.objects o where o.bucket_id = 'prouts' and o.name = p_path
                 and coalesce((o.metadata->>'size')::bigint, 0) <= 300000
                 and coalesce(o.metadata->>'mimetype', 'audio/') like 'audio/%');
$$;
revoke execute on function _file_ok(text) from public, anon, authenticated;
create or replace function _file_used(p_name text) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from prouts p where p.path = p_name) or exists (select 1 from group_prouts g where g.path = p_name);
$$;
revoke execute on function _file_used(text) from public;
grant execute on function _file_used(text) to anon, authenticated; -- appelée par les policies ci-dessous, donc par la clé publique

drop policy if exists "prouts: lecture publique" on storage.objects;       -- le bucket est public : les fichiers se lisent par leur URL sans cette règle
drop policy if exists "prouts: lecture des orphelins" on storage.objects;
create policy "prouts: lecture des orphelins" on storage.objects
  for select to anon, authenticated
  using (bucket_id = 'prouts' and not public._file_used(name));              -- l'API Storage en a besoin pour effacer un fichier
drop policy if exists "prouts: suppression des orphelins" on storage.objects;
create policy "prouts: suppression des orphelins" on storage.objects
  for delete to anon, authenticated
  using (bucket_id = 'prouts' and not public._file_used(name));

-- ---------- D. quotas par adresse (empreinte salée, jamais l'adresse elle-même) ----------
create table if not exists app_secrets (k text primary key, v text not null);
alter table app_secrets enable row level security;
insert into app_secrets (k, v) values ('ip_salt', gen_random_uuid()::text || gen_random_uuid()::text) on conflict do nothing;

create table if not exists ip_log (ip text not null, kind text not null, created_at timestamptz not null default now());
create index if not exists ip_log_idx on ip_log (ip, kind, created_at);
alter table ip_log enable row level security;

create or replace function _ip() returns text
language plpgsql stable security definer set search_path = public as $$
declare h json; a text;
begin
  begin h := nullif(current_setting('request.headers', true), '')::json; exception when others then return null; end;
  if h is null then return null; end if;
  a := coalesce(nullif(h->>'cf-connecting-ip', ''), nullif(trim(split_part(coalesce(h->>'x-forwarded-for', ''), ',', 1)), ''));
  if a is null then return null; end if;
  return encode(sha256(convert_to(a || (select s.v from app_secrets s where s.k = 'ip_salt'), 'UTF8')), 'hex');
end $$;
revoke execute on function _ip() from public, anon, authenticated;

-- compte une action pour l'adresse appelante ; false si elle a dépassé p_max sur 24 h (adresse inconnue : jamais bloquée)
create or replace function _ip_hit(p_kind text, p_max int) returns boolean
language plpgsql security definer set search_path = public as $$
declare a text := _ip();
begin
  if a is null then return true; end if;
  if (select count(*) from ip_log l where l.ip = a and l.kind = p_kind and l.created_at > now() - interval '1 day') >= p_max then return false; end if;
  insert into ip_log (ip, kind) values (a, p_kind);
  return true;
end $$;
revoke execute on function _ip_hit(text, int) from public, anon, authenticated;

-- ---------- C. appareils connus ----------
create table if not exists devices (
  device_id  uuid primary key,
  created_at timestamptz not null default now(),
  slow       boolean not null default false   -- inscrit alors que son adresse avait déjà créé 20 appareils dans la journée : confiance après 7 jours
);
alter table devices enable row level security;
-- les appareils d'avant ce correctif sont connus depuis leur première trace
insert into devices (device_id, created_at)
select d, min(t) from (
  select device_id d, created_at t from pioneers
  union all select device_id, created_at from prouts
  union all select device_id, created_at from votes
  union all select device_id, created_at from reports
  union all select device_id, joined_at from members
  union all select created_by, created_at from groups
) x group by d
on conflict do nothing;

create or replace function _seen(p_device uuid) returns devices
language plpgsql security definer set search_path = public as $$
declare d devices;
begin
  select * into d from devices where device_id = p_device;
  if d.device_id is null then
    insert into devices (device_id, slow) values (p_device, not _ip_hit('device', 20)) on conflict do nothing;
    select * into d from devices where device_id = p_device;
  end if;
  return d;
end $$;
revoke execute on function _seen(uuid) from public, anon, authenticated;

create or replace function _trusted(p_device uuid, p_after interval) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from devices d where d.device_id = p_device
                 and d.created_at < now() - (case when d.slow then interval '7 days' else p_after end));
$$;
revoke execute on function _trusted(uuid, interval) from public, anon, authenticated;

-- recompte un prout : seuls les votes d'appareils connus depuis une heure entrent dans la moyenne ;
-- il est masqué à partir de 3 signalements d'appareils connus depuis un jour ET venus de 3 adresses différentes.
alter table reports add column if not exists ip text; -- empreinte de l'adresse, effacée après deux jours (admin_mature)
create or replace function _recount(p_prout uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  update prouts p set votes_count = s.c, votes_sum = s.s
  from (select count(*)::int c, coalesce(sum(v.stars), 0)::int s from votes v where v.prout_id = p_prout and _trusted(v.device_id, interval '1 hour')) s
  where p.id = p_prout;
  update prouts p set reports_count = r.c, hidden = p.hidden or r.t >= 3
  from (select count(*)::int c,
               count(distinct coalesce(x.ip, x.device_id::text)) filter (where _trusted(x.device_id, interval '1 day'))::int t
        from reports x where x.prout_id = p_prout) r
  where p.id = p_prout;
end $$;
revoke execute on function _recount(uuid) from public, anon, authenticated;

create or replace function vote_prout(p_device uuid, p_prout uuid, p_stars int)
returns table (votes int, avg numeric)
language plpgsql security definer set search_path = public as $$
declare v_today int;
begin
  if p_stars not between 1 and 5 then raise exception 'note invalide'; end if;
  if exists (select 1 from prouts p where p.id = p_prout and p.device_id = p_device) then raise exception 'on ne vote pas pour soi'; end if;
  perform _seen(p_device);
  select count(*) into v_today from votes v where v.device_id = p_device and v.created_at > now() - interval '1 day';
  if v_today >= 300 then raise exception 'trop de votes aujourd''hui'; end if;
  if not _ip_hit('vote', 1500) then raise exception 'trop de votes aujourd''hui'; end if;
  insert into votes (prout_id, device_id, stars) values (p_prout, p_device, p_stars)
  on conflict (prout_id, device_id) do update set stars = excluded.stars, created_at = now();
  perform _recount(p_prout);
  -- ce que voit celui qui vient de noter : la moyenne comptée, plus sa propre note même si son appareil est trop récent
  return query select count(*)::int, case when count(*) = 0 then 0 else round(sum(v.stars)::numeric / count(*), 1) end
               from votes v where v.prout_id = p_prout and (v.device_id = p_device or _trusted(v.device_id, interval '1 hour'));
end $$;

create or replace function report_prout(p_device uuid, p_prout uuid, p_reason text default '')
returns void
language plpgsql security definer set search_path = public as $$
begin
  perform _seen(p_device);
  if not _ip_hit('report', 20) then return; end if; -- au-delà, on ne dit rien et on ne compte rien
  insert into reports (prout_id, device_id, reason, ip) values (p_prout, p_device, left(coalesce(p_reason, ''), 200), _ip())
  on conflict do nothing;
  perform _recount(p_prout);
end $$;

-- Pionnier : un appareil créé au-delà du quota de son adresse n'entre pas dans les 1000.
create or replace function claim_pioneer(p_device uuid) returns int
language plpgsql security definer set search_path = public as $$
declare v_rank int; d devices;
begin
  d := _seen(p_device);
  if d.slow and not exists (select 1 from pioneers where device_id = p_device) then return 100000; end if;
  insert into pioneers (device_id) values (p_device) on conflict do nothing;
  select count(*) into v_rank from pioneers where created_at <= (select created_at from pioneers where device_id = p_device);
  return v_rank;
end $$;

-- Publier : mêmes règles qu'avant, plus le dossier neutre et un quota par adresse.
create or replace function publish_prout(
  p_device uuid, p_initials text, p_country text, p_species text, p_jury int, p_path text, p_mime text, p_city text default null, p_title text default null
) returns uuid
language plpgsql security definer set search_path = public as $$
declare v_id uuid; v_today int; v_name text := upper(regexp_replace(trim(coalesce(p_initials, '')), '\s+', ' ', 'g')); v_title text := _title_clean(p_title);
begin
  if v_name !~ '^[[:alnum:] ._-]{2,12}$' or v_name !~ '[[:alnum:]]' then raise exception 'nom invalide'; end if;
  if _name_refused(v_name) then raise exception 'nom refusé'; end if;
  if p_country !~ '^[A-Z]{2}$' then raise exception 'pays invalide'; end if;
  if not _path_ok(p_device, p_path) then raise exception 'chemin invalide'; end if;
  if not _file_ok(p_path) then raise exception 'fichier absent'; end if;
  perform _seen(p_device);
  select count(*) into v_today from prouts where device_id = p_device and created_at > now() - interval '1 day';
  if v_today >= 20 then raise exception 'trop de prouts aujourd''hui'; end if;
  if not _ip_hit('publish', 60) then raise exception 'trop de prouts aujourd''hui'; end if;
  insert into prouts (device_id, initials, country, species, jury, path, mime, city, title)
  values (p_device, v_name, p_country, left(coalesce(p_species, ''), 40), greatest(0, least(10000, coalesce(p_jury, 0))), p_path, left(coalesce(p_mime, 'audio/mp4'), 40), nullif(left(trim(coalesce(p_city, '')), 40), ''), v_title)
  returning id into v_id;
  return v_id;
end $$;

create or replace function publish_group_prout(
  p_device uuid, p_group uuid, p_path text, p_mime text, p_species text, p_jury int,
  p_kind text default 'libre', p_theme text default null, p_target text default null, p_similarity int default null, p_title text default null
) returns uuid
language plpgsql security definer set search_path = public as $$
declare me members; v_id uuid; v_title text := _title_clean(p_title);
begin
  me := _member(p_device, p_group); if me.id is null then raise exception 'pas membre'; end if;
  if not _path_ok(p_device, p_path) then raise exception 'chemin invalide'; end if;
  if not _file_ok(p_path) then raise exception 'fichier absent'; end if;
  if (select count(*) from group_prouts p where p.member_id = me.id and p.created_at > now() - interval '1 day') >= 30 then raise exception 'trop de prouts aujourd''hui'; end if;
  insert into group_prouts (group_id, member_id, path, mime, species, jury, kind, theme, target, similarity, title)
  values (p_group, me.id, p_path, left(coalesce(p_mime, 'audio/mp4'), 40), left(coalesce(p_species, ''), 40), greatest(0, least(10000, coalesce(p_jury, 0))),
          coalesce(p_kind, 'libre'), left(p_theme, 60), left(p_target, 20), case when p_similarity is null then null else greatest(0, least(100, p_similarity)) end, v_title)
  returning id into v_id;
  return v_id;
end $$;

-- Le classement : le chemin d'un ancien dépôt (qui commence par l'identifiant de son auteur) n'est donné qu'à l'auteur.
-- Pour les autres il vaut null jusqu'au passage du robot (le prout est listé mais pas encore écoutable).
create or replace function top_prouts(p_device uuid, p_country text default null, p_limit int default 50)
returns table (
  id uuid, initials text, country text, species text, city text, jury int, path text, mime text,
  votes int, avg numeric, my_stars int, mine boolean, created_at timestamptz, title text
)
language sql security definer set search_path = public stable as $$
  select p.id, p.initials, p.country, p.species, p.city, p.jury,
         case when p.device_id = p_device or p.path not like p.device_id::text || '/%' then p.path end,
         p.mime,
         p.votes_count,
         case when p.votes_count = 0 then 0 else round(p.votes_sum::numeric / p.votes_count, 1) end,
         (select v.stars from votes v where v.prout_id = p.id and v.device_id = p_device),
         p.device_id = p_device,
         p.created_at, p.title
  from prouts p
  where p.approved and not p.hidden and (p_country is null or p.country = p_country)
  order by p.rank_score desc, p.votes_count desc, p.created_at desc
  limit greatest(1, least(100, p_limit));
$$;

-- Pour le robot et le script de déplacement : les fichiers encore rangés sous l'identifiant de leur auteur.
create or replace function admin_legacy(p_token uuid, p_limit int default 50)
returns table (kind text, id uuid, path text, mime text, folder text)
language sql stable security definer set search_path = public as $$
  select x.kind, x.id, x.path, x.mime, x.folder from (
    select 'prout'::text as kind, p.id, p.path, p.mime, _pub(p.device_id) as folder, p.created_at from prouts p where p.path like p.device_id::text || '/%'
    union all
    select 'group', g.id, g.path, g.mime, _pub(m.device_id), g.created_at from group_prouts g join members m on m.id = g.member_id where g.path like m.device_id::text || '/%'
  ) x
  where exists (select 1 from admins a where a.token = p_token)
  order by x.created_at
  limit greatest(1, least(500, p_limit));
$$;
-- Le fichier a été recopié dans le dossier neutre : on change le chemin et on renvoie l'ancien (à effacer ensuite).
create or replace function admin_repath(p_token uuid, p_kind text, p_id uuid, p_path text) returns text
language plpgsql security definer set search_path = public as $$
declare v_old text; v_dev uuid;
begin
  if not exists (select 1 from admins a where a.token = p_token) then raise exception 'jeton invalide'; end if;
  if p_kind = 'prout' then select p.path, p.device_id into v_old, v_dev from prouts p where p.id = p_id;
  elsif p_kind = 'group' then select g.path, m.device_id into v_old, v_dev from group_prouts g join members m on m.id = g.member_id where g.id = p_id;
  else raise exception 'genre inconnu'; end if;
  if v_old is null then raise exception 'prout inconnu'; end if;
  if p_path !~ ('^' || _pub(v_dev) || '/[A-Za-z0-9._-]+$') then raise exception 'chemin invalide'; end if;
  if not _file_ok(p_path) then raise exception 'fichier absent'; end if;
  if p_kind = 'prout' then update prouts set path = p_path where id = p_id; else update group_prouts set path = p_path where id = p_id; end if;
  return v_old;
end $$;
-- Ménage du robot : votes et signalements d'appareils devenus « connus », empreintes d'adresses de plus de deux jours.
create or replace function admin_mature(p_token uuid) returns int
language plpgsql security definer set search_path = public as $$
declare r record; n int := 0;
begin
  if not exists (select 1 from admins a where a.token = p_token) then raise exception 'jeton invalide'; end if;
  for r in select distinct prout_id from votes where created_at > now() - interval '8 days'
           union select distinct prout_id from reports where created_at > now() - interval '8 days' loop
    perform _recount(r.prout_id); n := n + 1;
  end loop;
  delete from ip_log where created_at < now() - interval '2 days';
  update reports set ip = null where ip is not null and created_at < now() - interval '2 days';
  return n;
end $$;

-- Un téléphone change d'identifiant (l'ancien a pu être lu dans un chemin) : tout ce qu'il possède suit.
-- C'est une fusion de p_old vers p_new, rejouable sans dégât : si la réponse s'est perdue, l'app rappelle au lancement
-- suivant avec les deux mêmes identifiants et récupère aussi ce qu'elle aurait fait entre-temps sous l'ancien.
create or replace function rotate_device(p_old uuid, p_new uuid) returns boolean
language plpgsql security definer set search_path = public as $$
begin
  if p_old is null or p_new is null or p_old = p_new then return false; end if;
  insert into devices (device_id, created_at, slow)
    select p_new, d.created_at, d.slow from devices d where d.device_id = p_old
    on conflict (device_id) do update set created_at = least(devices.created_at, excluded.created_at);
  if not exists (select 1 from devices where device_id = p_new) then perform _seen(p_new); end if; -- l'ancien était inconnu du serveur
  update prouts set device_id = p_new where device_id = p_old;
  update votes v set device_id = p_new where v.device_id = p_old
    and not exists (select 1 from votes w where w.prout_id = v.prout_id and w.device_id = p_new);
  delete from votes where device_id = p_old;
  update reports r set device_id = p_new where r.device_id = p_old
    and not exists (select 1 from reports w where w.prout_id = r.prout_id and w.device_id = p_new);
  delete from reports where device_id = p_old;
  -- groupes : s'il est déjà membre sous le nouvel identifiant, ses prouts du groupe passent à cette inscription
  update group_prouts gp set member_id = n.id
    from members o join members n on n.group_id = o.group_id and n.device_id = p_new
    where o.device_id = p_old and gp.member_id = o.id;
  update members m set device_id = p_new where m.device_id = p_old
    and not exists (select 1 from members w where w.group_id = m.group_id and w.device_id = p_new);
  delete from members where device_id = p_old;
  update pioneers set device_id = p_new where device_id = p_old and not exists (select 1 from pioneers where device_id = p_new);
  delete from pioneers where device_id = p_old;
  update groups set created_by = p_new where created_by = p_old;
  delete from devices where device_id = p_old;
  return true;
end $$;

grant execute on function admin_legacy(uuid, int) to anon, authenticated;
grant execute on function admin_repath(uuid, text, uuid, text) to anon, authenticated;
grant execute on function admin_mature(uuid) to anon, authenticated;
grant execute on function rotate_device(uuid, uuid) to anon, authenticated;

-- ═════════════════════════════════════════════════════════════════════════
--  DÉFIS DU JOUR (31/12/2026) : deux jeux en solo, un tirage par jour (à l'heure de Paris), le même pour tous.
--    1. PROUT MYSTÈRE : on écoute un prout du classement et on devine son pays parmi quatre. Un seul essai.
--    2. DUEL DU JOUR  : deux prouts, A et B ; on vote pour le meilleur.
--  Que des ajouts : aucune table, colonne ni fonction existante n'est touchée.
--
--  Le tirage (`daily`) se fait tout seul au premier appel du jour. Prouts retenus : en ligne (approuvés, non masqués)
--  et écoutables par tous (même règle que top_prouts : jamais un ancien chemin qui commence par l'identifiant de son
--  auteur). Un prout déjà sorti dans les 30 derniers jours n'est repris que s'il n'en reste pas d'autre.
--  Avant d'avoir répondu, l'app ne reçoit que de quoi jouer (le chemin du son, les quatre pays) : ni pays, ni titre,
--  ni auteur, ni identifiant du prout. Après : la bonne réponse, les prouts, et les résultats en pourcentages
--  seulement. Jamais un nombre de réponses (décision de Noa du 30/12/2026), juste `alone` quand on est le seul.
--  Garde-fous, comme pour les votes : appareil enregistré (_seen), quota par adresse (200 réponses par jour), et les
--  pourcentages ne comptent que les appareils connus depuis une heure (_trusted), plus la réponse de celui qui regarde.
--  Limite connue : le chemin du son figure aussi dans top_prouts, un tricheur peut donc y retrouver le pays ; et un
--  appareil jetable peut répondre pour voir la solution. Il n'y a rien à gagner côté serveur.
-- ═════════════════════════════════════════════════════════════════════════

-- Le tirage : une ligne par jour. Pas de clé étrangère vers `prouts` : un prout tiré peut être supprimé par son auteur
-- ou masqué dans la journée ; son jeu est alors retiré (s'il n'a pas encore de réponse) ou absent jusqu'au lendemain,
-- et la ligne garde la mémoire de ce qui est déjà sorti.
create table if not exists daily (
  day          date primary key,            -- le jour, à l'heure de Paris
  mystery_id   uuid,                        -- le prout mystère
  mystery_opts text[],                      -- les 4 pays proposés (le bon et 3 autres), dans l'ordre d'affichage, figé
  duel_a       uuid,                        -- les deux prouts du duel
  duel_b       uuid,
  created_at   timestamptz not null default now()
);
alter table daily enable row level security;

-- Les réponses : une par appareil, par jour et par jeu.
create table if not exists daily_answers (
  day        date not null,
  game       text not null check (game in ('mystery', 'duel')),
  device_id  uuid not null,
  choice     text not null,                 -- 'mystery' : un des 4 codes pays ; 'duel' : 'a' ou 'b'
  created_at timestamptz not null default now(),
  primary key (day, game, device_id)
);
alter table daily_answers enable row level security;

-- ---------- fonctions internes (jamais exposées à la clé publique) ----------

-- le jour en cours, à l'heure de Paris
create or replace function _daily_day() returns date
language sql stable set search_path = public as $$
  select (now() at time zone 'Europe/Paris')::date;
$$;

-- un prout peut-il servir de défi ? En ligne, avec un pays, et un fichier que tout le monde peut écouter.
create or replace function _daily_ok(p prouts) returns boolean
language sql stable set search_path = public as $$
  select coalesce(p.approved and not p.hidden and p.country ~ '^[A-Z]{2}$' and p.path not like p.device_id::text || '/%', false);
$$;

-- Les prouts qui peuvent servir, avec leur « fraîcheur » ; le tirage prend la plus petite d'abord, au hasard dedans.
--   0 = pas sorti depuis 30 jours ; 1 = déjà sorti, dans la moitié la plus ancienne ; 2 = dans la moitié la plus
--   récente ; 3 = déjà pris aujourd'hui par l'autre jeu.
-- (Avec peu de prouts, tout est vite « déjà sorti » : on pioche alors au hasard parmi les plus anciens, ce qui évite
--  de resservir un prout de la veille comme de rejouer les mêmes trios dans le même ordre.)
create or replace function _daily_pool(p_day date) returns table (id uuid, country text, tier int)
language sql stable security definer set search_path = public as $$
  with used as (
    select x.id, max(d.day) as last
    from daily d cross join lateral (values (d.mystery_id), (d.duel_a), (d.duel_b)) as x(id)
    where d.day between p_day - 30 and p_day and x.id is not null
    group by x.id
  )
  select p.id, p.country,
         case when u.last is null then 0
              when u.last = p_day then 3
              else (ntile(2) over (partition by (u.last < p_day) order by u.last, random()))::int end
  from prouts p left join used u on u.id = p.id
  where _daily_ok(p);
$$;

-- un jeu du tirage est-il jouable ? (ses prouts sont toujours en ligne ; le pays du mystère est bien parmi les 4)
create or replace function _daily_live(d daily, p_game text) returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce(case p_game
    when 'mystery' then exists (select 1 from prouts p where p.id = d.mystery_id and _daily_ok(p) and p.country = any (d.mystery_opts))
    when 'duel' then d.duel_a <> d.duel_b
                 and exists (select 1 from prouts p where p.id = d.duel_a and _daily_ok(p))
                 and exists (select 1 from prouts p where p.id = d.duel_b and _daily_ok(p))
    end, false);
$$;

-- Le tirage du jour, fait au premier appel. Deux appels en même temps : le second attend le premier (la ligne du jour
-- est verrouillée) et repart avec le même tirage. Un jeu qui n'a pas pu être tiré (pas assez de prouts) reste vide et
-- sera retenté à l'appel suivant ; un jeu dont un prout a disparu est retiré tant que personne n'y a répondu.
create or replace function _daily_row(p_day date) returns daily
language plpgsql security definer set search_path = public as $$
declare d daily; v_m uuid; v_c text; v_opts text[]; v_ids uuid[];
begin
  select t.* into d from daily t where t.day = p_day;
  if _daily_live(d, 'mystery') and _daily_live(d, 'duel') then return d; end if;  -- tous les appels, sauf le premier du jour

  insert into daily (day) values (p_day) on conflict (day) do nothing;
  select t.* into d from daily t where t.day = p_day for update;

  if not _daily_live(d, 'mystery') and not exists (select 1 from daily_answers x where x.day = p_day and x.game = 'mystery') then
    -- le prout : d'abord les plus « frais », et parmi eux un pays au hasard puis un prout de ce pays
    -- (sans cela, le pays qui a le plus de prouts serait la bonne réponse un jour sur deux)
    select q.id, q.country into v_m, v_c from (
      select o.id, o.country, o.tier, row_number() over (partition by o.tier, o.country order by random()) as rn
      from _daily_pool(p_day) o
    ) q order by q.tier, q.rn, random() limit 1;
    if v_m is not null then
      -- les 3 mauvais pays : de préférence des pays qui ont des prouts en ligne, sinon pris dans une petite liste
      select array_agg(z.c order by random()) into v_opts from (
        select v_c as c
        union all
        (select w.c from (
           select y.c, min(y.pri) as pri from (
             select distinct p.country as c, 0 as pri from prouts p where p.approved and not p.hidden
             union all
             select unnest(array['FR','US','ES','GB','DE','IT','BE','CH','CA','MX','FI','JP','BR']), 1
           ) y where y.c <> v_c group by y.c
         ) w order by w.pri, random() limit 3)
      ) z;
      update daily t set mystery_id = v_m, mystery_opts = v_opts where t.day = p_day;
    end if;
  end if;

  if not _daily_live(d, 'duel') and not exists (select 1 from daily_answers x where x.day = p_day and x.game = 'duel') then
    -- deux prouts différents ; le mystère du jour vient d'être écrit : il a la pire fraîcheur et n'est pris qu'en dernier recours
    select array_agg(q.id) into v_ids from (select o.id from _daily_pool(p_day) o order by o.tier, random() limit 2) q;
    if coalesce(array_length(v_ids, 1), 0) = 2 then
      update daily t set duel_a = v_ids[1], duel_b = v_ids[2] where t.day = p_day;
    end if;
  end if;

  select t.* into d from daily t where t.day = p_day;
  return d;
end $$;

-- Les résultats d'un jeu en pourcentages entiers dont la somme fait 100 (méthode du plus fort reste), dans l'ordre des
-- choix proposés. Ne comptent que les appareils connus depuis une heure, plus celui qui regarde. Aucun nombre ne sort.
create or replace function _daily_pct(p_day date, p_game text, p_opts text[], p_device uuid) returns json
language sql stable security definer set search_path = public as $$
  with o as (select t.opt, t.ord from unnest(p_opts) with ordinality as t(opt, ord)),
  c as (
    select o.opt, o.ord,
           (select count(*) from daily_answers a
            where a.day = p_day and a.game = p_game and a.choice = o.opt
              and (a.device_id = p_device or _trusted(a.device_id, interval '1 hour')))::int as c
    from o
  ),
  b as (select c.opt, c.ord, c.c, (sum(c.c) over ())::int as n from c),
  r as (
    select b.opt, b.ord, b.n, (100 * b.c) / b.n as base,
           row_number() over (order by (100 * b.c) % b.n desc, b.c desc, b.ord) as rk,
           100 - sum((100 * b.c) / b.n) over () as rest
    from b where b.n > 0
  )
  select json_build_object(
    'pct',   (select json_object_agg(r.opt, r.base + case when r.rk <= r.rest then 1 else 0 end order by r.ord) from r),
    'alone', (select max(r.n) = 1 from r));
$$;

-- ce qu'on dit d'un prout : son chemin seulement tant que le joueur n'a pas répondu, sa fiche ensuite
create or replace function _daily_card(p prouts, p_open boolean) returns json
language sql stable set search_path = public as $$
  select case when p_open
    then json_build_object('path', p.path, 'id', p.id, 'title', p.title, 'species', p.species, 'initials', p.initials, 'country', p.country)
    else json_build_object('path', p.path) end;
$$;

-- L'état des deux jeux pour un appareil. Un jeu absent (pas assez de prouts, ou prout disparu) vaut null.
create or replace function _daily_state(p_device uuid, d daily) returns json
language plpgsql security definer set search_path = public as $$
declare m prouts; a prouts; b prouts; v_choice text; r json; j_m json; j_d json;
begin
  if d.day is null then return null; end if;

  select p.* into m from prouts p where p.id = d.mystery_id and _daily_ok(p) and p.country = any (d.mystery_opts);
  if m.id is not null then
    select x.choice into v_choice from daily_answers x where x.day = d.day and x.game = 'mystery' and x.device_id = p_device;
    if v_choice is null then
      j_m := json_build_object('done', false, 'prout', _daily_card(m, false), 'options', to_json(d.mystery_opts));
    else
      r := _daily_pct(d.day, 'mystery', d.mystery_opts, p_device);
      j_m := json_build_object('done', true, 'prout', _daily_card(m, true), 'options', to_json(d.mystery_opts),
                               'choice', v_choice, 'answer', m.country, 'correct', v_choice = m.country,
                               'pct', r->'pct', 'alone', r->'alone');
    end if;
  end if;

  select p.* into a from prouts p where p.id = d.duel_a and _daily_ok(p);
  select p.* into b from prouts p where p.id = d.duel_b and _daily_ok(p);
  if a.id is not null and b.id is not null and a.id <> b.id then
    v_choice := null;
    select x.choice into v_choice from daily_answers x where x.day = d.day and x.game = 'duel' and x.device_id = p_device;
    if v_choice is null then
      j_d := json_build_object('done', false, 'a', _daily_card(a, false), 'b', _daily_card(b, false));
    else
      r := _daily_pct(d.day, 'duel', array['a', 'b'], p_device);
      j_d := json_build_object('done', true, 'a', _daily_card(a, true), 'b', _daily_card(b, true),
                               'choice', v_choice, 'pct', r->'pct', 'alone', r->'alone');
    end if;
  end if;

  return json_build_object('day', d.day, 'mystery', j_m, 'duel', j_d);
end $$;

-- ---------- API ----------

-- Les défis du jour pour cet appareil (p_device peut être null : on reçoit alors de quoi jouer, sans réponse).
--   { "day": "2026-12-31",
--     "mystery": { "done": false, "prout": { "path": "…" }, "options": ["FI","FR","MX","US"] },
--     "duel":    { "done": false, "a": { "path": "…" }, "b": { "path": "…" } } }
-- Après réponse (done = true) : "prout" / "a" / "b" portent aussi id, title, species, initials, country ; s'ajoutent
-- "choice", "pct" (pourcentages par choix, somme 100), "alone", et pour le mystère "answer" et "correct".
create or replace function daily_get(p_device uuid) returns json
language plpgsql security definer set search_path = public as $$
begin
  return _daily_state(p_device, _daily_row(_daily_day()));
end $$;

-- Répondre : p_game = 'mystery' (p_choice = un des 4 pays) ou 'duel' (p_choice = 'a' ou 'b'). Une seule réponse par
-- jour et par jeu : la suivante ne change rien et renvoie l'état, comme daily_get. p_day (facultatif) : le jour reçu
-- de daily_get ; s'il n'est plus le jour en cours (minuit est passé entre l'écoute et la réponse), la réponse est
-- refusée au lieu de compter pour un défi que le joueur n'a pas entendu.
create or replace function daily_answer(p_device uuid, p_game text, p_choice text, p_day date default null) returns json
language plpgsql security definer set search_path = public as $$
declare v_day date := _daily_day(); d daily; v_choice text;
begin
  if p_device is null then raise exception 'appareil manquant'; end if;
  if p_game is null or p_game not in ('mystery', 'duel') then raise exception 'jeu inconnu'; end if;
  if p_day is not null and p_day <> v_day then raise exception 'défi terminé'; end if;
  perform _daily_row(v_day);                                             -- fait le tirage s'il n'existe pas encore
  select t.* into d from daily t where t.day = v_day for share;         -- et le fige le temps d'écrire la réponse
  if not _daily_live(d, p_game) then raise exception 'pas de défi aujourd''hui'; end if;
  if p_game = 'mystery' then
    v_choice := upper(trim(coalesce(p_choice, '')));
    if not (v_choice = any (d.mystery_opts)) then raise exception 'choix invalide'; end if;
  else
    v_choice := lower(trim(coalesce(p_choice, '')));
    if v_choice not in ('a', 'b') then raise exception 'choix invalide'; end if;
  end if;
  if not exists (select 1 from daily_answers x where x.day = v_day and x.game = p_game and x.device_id = p_device) then
    perform _seen(p_device);
    if not _ip_hit('daily', 200) then raise exception 'trop de réponses aujourd''hui'; end if;
    insert into daily_answers (day, game, device_id, choice) values (v_day, p_game, p_device, v_choice) on conflict do nothing;
  end if;
  return _daily_state(p_device, d);
end $$;

revoke execute on function _daily_day() from public, anon, authenticated;
revoke execute on function _daily_ok(prouts) from public, anon, authenticated;
revoke execute on function _daily_pool(date) from public, anon, authenticated;
revoke execute on function _daily_live(daily, text) from public, anon, authenticated;
revoke execute on function _daily_row(date) from public, anon, authenticated;
revoke execute on function _daily_pct(date, text, text[], uuid) from public, anon, authenticated;
revoke execute on function _daily_card(prouts, boolean) from public, anon, authenticated;
revoke execute on function _daily_state(uuid, daily) from public, anon, authenticated;
grant execute on function daily_get(uuid) to anon, authenticated;
grant execute on function daily_answer(uuid, text, text, date) to anon, authenticated;
