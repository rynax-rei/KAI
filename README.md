# KAI

KAI is a dark project workspace with private accounts and shared team workspaces.

## Cloud setup

1. Create a project at https://supabase.com/dashboard.
2. In SQL Editor, run the full `supabase/schema.sql` file.
3. In Project Settings → API, copy the Project URL and anon / publishable key. Do not use the service-role key in the browser.
4. Open KAI → Connect backend and paste the Project URL and anon / publishable key.
5. In Authentication → URL Configuration, add the exact KAI Pages redirect (`https://monika14r-m.github.io/KAI/`) to the allowed redirect URLs. Set the Site URL to `https://monika14r-m.github.io/KAI/` as well, and make sure the Google OAuth callback URI is the Supabase callback URL shown in its provider settings.

## Enable Google sign-in

1. In Supabase, open Authentication → Sign In / Providers → Google and enable it.
2. Create a Google OAuth client in Google Cloud Console (OAuth client ID, Web application).
3. Add the Supabase OAuth callback URL shown on the Google provider setup page to the Google Cloud authorized redirect URIs.
4. Paste the Google client ID and client secret into the Supabase Google provider settings and save.

## Enable mobile SMS OTP

1. In Supabase, open Authentication → Sign In / Providers → Phone and enable phone sign-in.
2. Configure an SMS provider (for example Twilio) and its credentials/template in Supabase. SMS delivery is provider-dependent and may incur charges.
3. Users enter their phone number in international format, e.g. `+919876543210`, request an OTP, then verify the code.

## Sharing work

- Each new account starts with its own private workspace.
- Click Invite to create an invite code (expires after 7 days), then share it only with the intended teammate.
- The teammate signs in, clicks Invite, and enters the code.
- Click Account to switch between workspaces.
- Everyone in a shared workspace can see and edit its tasks and projects; changes sync live.

## Security and limitations

- Supabase Row Level Security restricts workspace data to members.
- Never paste the Supabase service-role key into KAI.
- Invite codes grant membership; share them only with intended collaborators.
- KAI stores each workspace as one shared data document. Simultaneous edits can overwrite one another (last-write-wins).
- Existing browser-only tasks are preserved when the first cloud workspace is initialized, provided the local browser data is still present.

## Local development

This is a static app. Serve `index.html` from a local static server. Supabase settings are stored in that browser's local storage.