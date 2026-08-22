# AF Cars - Cloud Backend

Minimal Firebase backend for the AF Cars dealership app.

## What's included

- `index.js` - callable functions (health check, admin claim) and a Firestore
  trigger that creates smart-match alerts when a matching vehicle is added.
- `firestore.rules` / `storage.rules` - role-based security (signed-in staff
  read, admin writes).
- `firestore.indexes.json` - composite indexes used by the app queries.

## Local development

```bash
cd functions
npm install
npm run serve        # starts the emulator
```

## Deploy

```bash
firebase login
firebase deploy
```

## Next steps

- Verify admin phone number before granting the `admin` custom claim.
- Replace `LocalSyncService` in the Flutter app with Firestore sync
  (push local Hive changes, subscribe to Firestore streams).
- Add a WhatsApp notification trigger when a lead or booking changes status.
