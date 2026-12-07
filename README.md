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

Vercel does not compile Flutter. The compiled site is `public/` plus a root `index.html`. After Dart changes, refresh that output, then push:

```bash
bash tool/sync_vercel_web.sh
git add public index.html
git commit -m "Update Vercel web build"
git push
```

In the Vercel project:

- Root Directory: **empty / `.`**
- Framework Preset: **Other**
- Build Command: **leave empty** (uncheck Override)
- Output Directory: **leave empty** (uncheck Override)

Redeploy. Open `https://<project>.vercel.app` — you should see Clinic OS sign-in.
