# AI-DIAGNOSTICS
AI-powered device diagnostics and repair workshop manager.

## Connect the free AI (Gemini)
1. Get a key at https://aistudio.google.com/apikey (no card needed).
2. Supabase dashboard > Edge Functions > Secrets: add `GEMINI_API_KEY`.
3. Edge Functions > Deploy a new function > Via Editor. Name it `diagnose`,
   paste `supabase/functions/diagnose/index.ts`, deploy.
4. In the function's settings, turn **Verify JWT** off so guests can use it.

CLI instead:

    npx supabase login
    npx supabase secrets set GEMINI_API_KEY=your_key --project-ref zjyrcnfmbcttxutfrarb
    npx supabase functions deploy diagnose --no-verify-jwt --project-ref zjyrcnfmbcttxutfrarb

## Database
Run `setup.sql` once. Sign up in the app, then make yourself admin:

    update public.profiles set role = 'admin' where email = 'you@example.com';

Approve a technician the same way with `role = 'staff'`.

## Run locally
    npx serve .
