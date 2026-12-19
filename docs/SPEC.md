# Clinic OS — Product Spec

Multi-clinic doctor management system. One SuperAdmin platform provisions clinics; each clinic runs its own staff, patients, appointments, diagnoses, and optional inventory.

## Stakeholders and capabilities

### 1. SuperAdmin

Platform operator. Not tied to a clinic.

- Create a clinic with full details (name, legal/registration number, address, city, state, pincode, phone, email).
- Create the clinic Admin account in the same flow. **Login is email or phone number plus password** — SuperAdmin must set a password and at least one of email or phone, then share those credentials with the clinic admin.
- Change login credentials of existing clinic admins.
- Configure which features that clinic may use: Inventory, Appointments, Prescriptions, Patient history, Staff management.
- Activate or deactivate a clinic. A deactivated clinic cannot log in.
- Activate or deactivate a clinic Admin account independently of the clinic.

### 2. Doctor

Account is created by clinic Admin (seeded on a demo clinic). One doctor login can own **multiple clinic locations**.

- Sign in once. The header **Select clinic** control sets the active location. Patients, doctors/staff, appointments, inventory, and prescriptions are isolated to that clinic until the header selection changes.
- Add another clinic at a different address. Feature flags copy from the current location; SuperAdmin can still change them later.
- Staff created at location A cannot operate location B. The doctor appears on every location they own.
- Create employee profiles: Compounder, Assistant Doctor, or other staff assigned to the **active** location.
- Change login credentials (email, phone, password) of employee profiles they created.
- Diagnose a patient: record disease, remedies, and clinical notes — only patients of the active location.
- Prescribe medicine from that location’s inventory (quantity decremented) **or** from an external medical store (inventory unchanged).
- Cannot prescribe from inventory when the item is out of stock; must use medical store or another item.

### 3. Patient

Patients do not self-register in v1. Staff registers them.

- Register with **mobile number** (unique per clinic) plus name, age, gender, address, blood group.
- Registration is done by a Compounder or any user the doctor/admin assigned.
- Schedule appointments (Compounder or assigned employee).
- Maintain visit history: diagnoses, prescriptions, appointments.

### 4. Inventory

Feature-flagged per clinic. Hidden when SuperAdmin disables Inventory for that clinic.

- Stock medicines and other medical equipment (SKU, quantity, unit, min-stock threshold, price, expiry).
- Prescribing from inventory decrements quantity.
- When quantity is at or below `minStock`, show an **out-of-stock / low-stock notification** in the portal before the item is fully gone.

### 5. Compounder / Assistant Doctor / staff created by doctor or admin

- Register patients.
- Maintain inventory (when the clinic feature is on).
- Schedule appointments.

### 6. Clinic Admin

Clinic operator created by SuperAdmin.

- Activate/deactivate clinic staff (not the SuperAdmin).
- Create doctors and staff.
- Change login credentials of clinic staff and doctors.
- See clinic dashboard, patients, appointments, inventory (if enabled).

## Roles

| Role | Scope | Typical access |
| --- | --- | --- |
| SuperAdmin | Platform | Clinics, clinic admins, feature flags, activate/deactivate |
| ClinicAdmin | One clinic | Staff, doctors, dashboard, all enabled clinic features |
| Doctor | One login, many locations | Switch location, add location, staff they create at the active location, diagnose, prescribe, patients, appointments |
| AssistantDoctor | One clinic | Register patients, inventory, schedule appointments, assist diagnosis |
| Compounder | One clinic | Register patients, inventory, schedule appointments |
| Staff | One clinic | Register patients, schedule appointments (inventory if granted by clinic feature) |

## Feature flags (per clinic)

- `inventory` — stock, low-stock alerts, prescribe-from-inventory
- `appointments` — schedule and manage visits
- `prescriptions` — doctor prescribe flow
- `patientHistory` — longitudinal patient record
- `staffManagement` — doctor/admin create employees

Disabled features are hidden in navigation and rejected in the store.

## Account status

- Clinic `active` / `inactive` — inactive clinic blocks every user in that clinic.
- User `active` / `inactive` — inactive user cannot log in.

## Authentication

- Staff and clinic admins sign in with **email or 10-digit phone** plus password.
- When SuperAdmin or a doctor/admin creates an account, password is required and at least one of email or phone is required.
- Email (if set) is unique across users. Phone (if set) is unique across users.

## Data rules

- Tenant isolation: clinic users only see their **active clinic’s** patients, stock, appointments, and staff. A doctor with several locations still cannot mix data across them.
- SuperAdmin sees all clinics; does not treat patients.
- Patient mobile is unique **within a clinic**.
- Prescription source is either `inventory` (decrements stock) or `medicalStore` (no stock change).
- Low-stock alert when `quantity <= minStock`.

## Clients

- **Flutter** single codebase: web, Android, iOS.
- Web is a static Flutter build hosted on **Vercel** (SPA). Vercel does not compile Flutter; CI (GitHub Actions) or a local `flutter build web` produces `build/web`.

## Persistence (v1)

In-memory clinic store persisted to `shared_preferences` (browser `localStorage` on web). Demo credentials are seeded on first launch. Production multi-device sync requires a later backend (Postgres); repository interfaces are written so a remote API can replace the local store.

## Demo seed

See README for login emails and passwords. One demo clinic (“Sunrise Clinic”) ships with inventory enabled, sample patients, stock, and a low-stock item so alerts are visible.
