# ALF Cars - Cloud Backend

Firebase backend for the ALF Cars dealership app.

## What's included

- `index.js` - callable functions (health check, admin claim verified against
  the registered admin phone) and a Firestore trigger that creates smart-match
  alerts when a matching vehicle is added.
- `firestore.rules` / `storage.rules` - role-based security (signed-in staff
  read and update; admins delete; settings sync shared across devices).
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

- Add a WhatsApp notification trigger when a lead or booking changes status.
- Upload vehicle photos to Firebase Storage so images follow cars across
  devices (the app currently stores photo file paths locally).
