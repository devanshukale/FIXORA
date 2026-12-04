# Fixora Apps

Shared workspace for the Fixora Technician and Hardware mobile apps. Each app stays in its own folder so the teams can work independently while sharing one repository.

## Apps

- `apps/technician` — Fixora Technician Partner
- `apps/hardware` — Fixora Hardware Partner
- `apps/customer` — reserved for the Customer app

## Run an app

Open the app's folder in VS Code or Android Studio, then run Flutter from that folder. For example:

```sh
cd apps/technician
flutter pub get
flutter run
```

Use `apps/hardware` in place of `apps/technician` to run the Hardware app.

## Shared backend

The Technician and Hardware apps use the same Firebase project configuration for the shared shop listings. Keep app-specific code inside each app folder. Do not commit signing keys, `local.properties`, generated `build/` folders, or credentials.

## Team workflow

Create a branch for a change, commit only the app and files you changed, then push the branch and open a pull request for review.
