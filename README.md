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

Keep **Root Directory** as the repo root (`.`). In Vercel project settings:

- Framework Preset: **Other**
- Build Command: `bash vercel-build.sh`
- Output Directory: `build/web`
- Install Command: `echo Skipping npm install`

Turn **off** “Override” on those fields so `vercel.json` is used. A 404 / “This page doesn’t exist” means Vercel served the source instead of `build/web`.

The first deploy clones the Flutter SDK and can take several minutes. Then Redeploy.

Local alternative:

```bash
flutter build web --release --base-href /
npx vercel deploy build/web --prod
```
