-- The seven test people, for the local stack only.
--
-- Each is a real Supabase account, so every access rule is tested for real
-- from Sprint 0. The "Sign in as" list in development builds signs in as
-- them. Friends never see them; Sprint 4 removes them from the live project.
--
-- Ids run 00000000-0000-4000-8000-000000000001 to ...007, in the order
-- below, so tests can name a person. All seven share one password, which
-- only exists on the local stack: test-person-local

with people (n, first_name) as (
  values
    (1, 'Sam'),
    (2, 'Jordan'),
    (3, 'Alex'),
    (4, 'Riley'),
    (5, 'Casey'),
    (6, 'Morgan'),
    (7, 'Taylor')
),
accounts as (
  select
    ('00000000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid as id,
    lower(first_name) || '@example.test' as email,
    first_name
  from people
),
new_users as (
  insert into auth.users (
    instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
    raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
    confirmation_token, email_change, email_change_token_new, recovery_token
  )
  select
    '00000000-0000-0000-0000-000000000000', id, 'authenticated', 'authenticated',
    email, extensions.crypt('test-person-local', extensions.gen_salt('bf')), now(),
    '{"provider": "email", "providers": ["email"]}'::jsonb,
    jsonb_build_object('first_name', first_name), now(), now(),
    '', '', '', ''
  from accounts
  returning id, email
)
insert into auth.identities (
  id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at
)
select
  gen_random_uuid(), id, id::text,
  jsonb_build_object('sub', id::text, 'email', email, 'email_verified', true),
  'email', now(), now(), now()
from new_users;
