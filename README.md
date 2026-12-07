# Clinic OS

Multi-clinic doctor management in **Flutter** (web, Android, iOS). SuperAdmin provisions clinics; each clinic runs doctors, compounders, patients, appointments, diagnoses, and inventory.

Product rules live in [`docs/SPEC.md`](docs/SPEC.md).

Sign in with the email and password SuperAdmin issued for the clinic. Do not publish login credentials on the sign-in screen.

v1 data stays in the browser / device (`shared_preferences`). Reset from SuperAdmin → *Reset demo data*.

## Run

```bash
flutter pub get
flutter run -d chrome          # web
flutter run                    # iOS / Android simulator
```

## Deploy web to Vercel

Vercel does not compile Flutter. Build the static web bundle, then deploy `build/web`.

```bash
flutter build web --release --base-href /
npx vercel deploy build/web --prod
```

Or push to GitHub and use `.github/workflows/deploy-web.yml` (set `VERCEL_TOKEN`, `VERCEL_ORG_ID`, `VERCEL_PROJECT_ID`).

`vercel.json` rewrites unknown paths to `index.html` so Flutter deep links work.
