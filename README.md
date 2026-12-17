# KAI

KAI is a dark project workspace with private accounts and shared team workspaces.

## Turn on accounts and cloud sync

1. Create a free project at https://supabase.com/dashboard.
2. Open SQL Editor and run the complete contents of `supabase/schema.sql`.
3. In Project Settings → API, copy the Project URL and anon / publishable key. Never use the `service_role` / secret key in a browser.
4. Open your KAI site. Choose Connect backend, paste the Project URL and anon / publishable key, and save.
5. Create an account with your email and a password of at least 8 characters. If email confirmation is enabled, confirm your email before signing in.

## Sharing work

- Each account starts with a private workspace.
- Click Invite to create an invite code (expires after 7 days), then share it with a teammate.
- The teammate signs in, clicks Invite, and enters the code.
- Click Account and enter a workspace number to switch between workspaces.
- Everyone in a shared workspace can see and edit its tasks and projects. Changes sync live.

## Security and limitations

- Supabase Row Level Security restricts workspace data to members.
- Never paste the Supabase `service_role` key into KAI.
- Invite codes grant membership; share them only with intended collaborators.
- KAI stores each workspace as one shared data document. Simultaneous edits can overwrite one another (last-write-wins).
- Existing browser-only tasks are not automatically uploaded. Export a JSON backup from the previous version before switching.

## Local development

This is a static app. Serve `index.html` from a local static server. Supabase settings are stored in that browser's local storage.