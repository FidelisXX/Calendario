-- ============================================================
--  04 — Login com Google
-- ============================================================
--  Independente das outras; pode rodar a qualquer momento depois da 01.
--
--  Como as contas são sincronizadas pelo e-mail:
--  o Supabase Auth faz "automatic identity linking". Quando alguém entra
--  com o Google e já existe um usuário com o MESMO e-mail (confirmado),
--  a identidade Google é anexada a esse usuário: mesmo auth.users.id,
--  portanto o mesmo perfil (papel e igreja). Nada é copiado nem migrado.
--  A senha antiga continua valendo.
--
--  E-mail que ainda não existe no app → conta nova, perfil 'lider' sem
--  igreja (trigger abaixo), aguardando liberação, como no cadastro normal.
-- ============================================================

-- 1) O Google manda o nome em full_name/name. Usa o que vier.
create or replace function public.criar_perfil_novo_usuario()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, name, email)
  values (
    new.id,
    coalesce(nullif(new.raw_user_meta_data ->> 'name', ''),
             nullif(new.raw_user_meta_data ->> 'full_name', ''), ''),
    lower(new.email))
  on conflict (id) do nothing;
  return new;
end $$;


-- ------------------------------------------------------------
-- 2) CONSULTAS DE CONFERÊNCIA (só leitura; rode quando quiser)
-- ------------------------------------------------------------

-- 2a) Contas com e-mail NÃO confirmado: o Supabase não vincula o Google a
--     elas (proteção contra tomada de conta). Confirme no painel
--     (Authentication → Users) ou peça para a pessoa usar "Esqueci minha senha".
-- select u.email, p.role, p.igreja_id, u.created_at
--   from auth.users u left join public.profiles p on p.id = u.id
--  where u.email_confirmed_at is null
--  order by u.email;

-- 2b) Quem já entrou com o Google (e se é conta antiga vinculada):
-- select u.email, p.role, i.provider, i.created_at as vinculado_em, u.created_at as conta_criada_em
--   from auth.identities i
--   join auth.users u on u.id = i.user_id
--   left join public.profiles p on p.id = u.id
--  where i.provider = 'google'
--  order by i.created_at desc;

-- 2c) E-mails duplicados que escaparam do vínculo (deveria voltar vazio):
-- select lower(email), count(*) from auth.users group by 1 having count(*) > 1;
