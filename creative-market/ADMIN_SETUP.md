# KAIROS Creative Market — owner admin setup

The admin console is gated by the trusted Supabase Auth claim `app_metadata.role = "admin"`. A normal user cannot set this value through the browser.

## Assign the owner account

1. Sign up for KAIROS Creative Market using the account that should own marketplace administration.
2. Confirm the email address if the Supabase project requires it.
3. Open the **kairos ai** Supabase project and open the SQL Editor.
4. Replace `owner@example.com` below with the exact email address of the owner account, then run the SQL:

```sql
update auth.users
set raw_app_meta_data =
  coalesce(raw_app_meta_data, '{}'::jsonb) || jsonb_build_object('role', 'admin')
where lower(email) = lower('owner@example.com');

update public.market_profiles
set role = 'admin'
where user_id = (
  select id from auth.users
  where lower(email) = lower('owner@example.com')
);
```

5. Confirm both updates affected one account. Sign out of KAIROS and sign back in so the new trusted claim appears in the session.
6. Open **My workspace**. The admin console should appear.

## Security notes
- Only use the Supabase project owner's SQL Editor or a trusted server-side Admin API for this operation.
- Never set admin access through `raw_user_meta_data`, a browser form, or a client-side key.
- Never put a Supabase secret/service-role key in the website.
- Keep the owner account protected with a strong unique password and multi-factor authentication where available.
- Admin settlement controls only record that an external payment was checked and settled; they do not move money.
