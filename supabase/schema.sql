-- Music Creative Factory · Pro Tools Challenge
-- Comptes joueurs et classement en ligne. À coller dans Supabase › SQL Editor › New query › Run.

-- 1. Profils : un par joueur, avec sa progression (XP, étoiles, Métiers, scores locaux)
create table if not exists public.profiles (
  id          uuid primary key references auth.users on delete cascade,
  pseudo      text not null check (char_length(pseudo) between 2 and 18),
  progress    jsonb not null default '{}'::jsonb,
  updated_at  timestamptz not null default now()
);

-- 2. Scores : une ligne par partie terminée (concours, Métiers, inversé, contre-la-montre)
create table if not exists public.scores (
  id          bigint generated always as identity primary key,
  user_id     uuid not null default auth.uid() references auth.users on delete cascade,
  pseudo      text not null check (char_length(pseudo) between 1 and 18),
  mode        text not null check (char_length(mode) <= 60),
  score       integer not null check (score between 1 and 100000),
  detail      text check (char_length(detail) <= 60),
  created_at  timestamptz not null default now()
);
create index if not exists scores_rank on public.scores (score desc);

-- 3. Sécurité : chacun ne lit et n'écrit que son profil ; tout le monde lit le classement ;
--    seul un joueur connecté publie, et uniquement en son nom.
alter table public.profiles enable row level security;
alter table public.scores   enable row level security;

drop policy if exists "profil lu par son joueur"      on public.profiles;
drop policy if exists "profil créé par son joueur"    on public.profiles;
drop policy if exists "profil modifié par son joueur" on public.profiles;
create policy "profil lu par son joueur"      on public.profiles for select to authenticated using (auth.uid() = id);
create policy "profil créé par son joueur"    on public.profiles for insert to authenticated with check (auth.uid() = id);
create policy "profil modifié par son joueur" on public.profiles for update to authenticated using (auth.uid() = id) with check (auth.uid() = id);

drop policy if exists "classement public"         on public.scores;
drop policy if exists "score publié par son joueur" on public.scores;
create policy "classement public"           on public.scores for select to anon, authenticated using (true);
create policy "score publié par son joueur" on public.scores for insert to authenticated with check (auth.uid() = user_id);

-- 4. Limite anti-abus : 30 scores par joueur et par heure au maximum
create or replace function public.limite_scores() returns trigger language plpgsql security definer set search_path = public as $$
begin
  if (select count(*) from public.scores where user_id = new.user_id and created_at > now() - interval '1 hour') >= 30 then
    raise exception 'Trop de scores envoyés : réessaie plus tard';
  end if;
  return new;
end $$;
drop trigger if exists scores_limite on public.scores;
create trigger scores_limite before insert on public.scores for each row execute function public.limite_scores();

-- 5. Détecteur de jeu automatisé : note 0-100 et indices relevés ; les parties notées 60+ restent hors classement
alter table public.scores add column if not exists bot smallint not null default 0 check (bot between 0 and 100);
alter table public.scores add column if not exists flags text check (char_length(flags) <= 200);
drop policy if exists "classement public" on public.scores;
create policy "classement public" on public.scores for select to anon, authenticated using (bot < 60);

-- 6. Retours des joueurs (bouton « Ton avis ») : écriture par tous, lecture réservée au tableau de bord
create table if not exists public.feedback (
  id bigint generated always as identity primary key, created_at timestamptz not null default now(),
  kind text not null check (kind in ('bug','raccourci','idee','autre')),
  message text not null check (char_length(message) between 5 and 3000),
  email text check (email is null or (char_length(email) <= 200 and email ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$')),
  context jsonb not null default '{}'::jsonb check (pg_column_size(context) < 4000),
  user_id uuid default auth.uid(),
  status text not null default 'nouveau' check (status in ('nouveau','en cours','traité','rejeté')));
alter table public.feedback enable row level security;
create policy "feedback envoyé par tous" on public.feedback for insert to anon, authenticated
  with check (status = 'nouveau' and (user_id is null or user_id = (select auth.uid())));

-- 7. Classement : meilleur score de chaque joueur par mode (la sécurité des scores s'applique à la vue)
create index if not exists scores_best on public.scores (user_id, mode, score desc) where bot < 60;
create or replace view public.classement with (security_invoker = true) as
  select distinct on (user_id, mode) user_id, pseudo, mode, score, created_at
  from public.scores where bot < 60 order by user_id, mode, score desc, created_at asc;
grant select on public.classement to anon, authenticated;

-- 8. Administration (admin.html) : liste des administrateurs, droits de lecture et fonction des inscrits
--    Les fonctions SECURITY DEFINER vérifient elles-mêmes is_admin() : un joueur ordinaire obtient une erreur.
create table if not exists public.admins (user_id uuid primary key references auth.users on delete cascade, added_at timestamptz not null default now());
alter table public.admins enable row level security;
-- (politiques, is_admin() et admin_inscrits() : voir la migration « administration »)
-- Ajouter un administrateur :
--   insert into public.admins (user_id) select id from auth.users where email = 'adresse@exemple.fr';
