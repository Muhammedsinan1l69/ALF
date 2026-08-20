# AF Cars – Product Architecture & Technical Specification

**Project Name:** AF Cars – Dealership Management System

**Platform:** Android (Optimized for Tablets & Smartphones)

**Technology Stack:** Flutter (Frontend), Firebase & Local Cache (Backend & Cloud Sync)

**Document Type:** Client Proposal & Functional Workflow Specification

## 1. Executive Summary

- AF Cars is an enterprise-grade mobile application built to streamline automobile dealership operations. It unifies inventory control, lead tracking, test-drive logging, administrative classification, and customer communications into a single platform.
- The system features an Offline-First Architecture. Showroom salesmen and managers can perform all operations without an active internet connection. As soon as connectivity is restored, all data automatically synchronizes across all connected devices in the showroom.

## 2. System Architecture & Offline Sync Mechanism

```
                       ┌──────────────────────────────┐
                       │        AF CARS CLOUD         │
                       │ Firestore, Storage, Auth API │
                       └──────────────┬───────────────┘
                                      │
                         Auto-Sync / 2-Way Live Sync
                                      │
             ┌────────────────────────┴────────────────────────┐
             ▼                                                 ▼
┌─────────────────────────┐                       ┌─────────────────────────┐
│     TABLET 1 (Sales)    │                       │     TABLET 2 (Admin)    │
│  Local DB (Encrypted)   │                       │  Local DB (Encrypted)   │
└─────────────────────────┘                       └─────────────────────────┘
```

### How Offline & Multi-Device Sync Works

- **Local-First Database:** Every read and write transaction happens instantly on the tablet's local storage (no loading spinners or offline crashes).
- **Background Cloud Push:** When online, changes are written to the cloud database (Firebase) automatically.
- **Multi-Device Live Sync:** When Device A adds a vehicle or updates a test drive, Firebase sends real-time updates to Device B, Device C, etc., updating their local caches immediately.
- **Role-Based Field Security:** Sensitive fields (such as vehicle ownership type: Owned vs. Park & Sale) are restricted at database and UI levels, visible only on authenticated Admin devices.
- **Data Security:** If a device is damaged or lost, zero data is lost. A new tablet can sync the entire database from the cloud within seconds.

## 3. Detailed Screen & Feature Breakdown

### 3.1. Launch & Onboarding

- **Custom Brand Experience:** Seamless animated splash screen displaying the AF Cars brand identity on app launch.
- **Instant Session Recovery:** Fast-loads the local database directly to avoid login delays on showroom floors.

### 3.2. Main Sales Dashboard & Inventory Search

- **Sales-Optimized UI:** Designed for quick lookups during customer interactions.
- **Smart Filter & Search Engine:** Instant search by Brand, Model, Year, Transmission, Price range, or Fuel type.
- **Vehicle Detail Card:** High-resolution photo gallery, specifications sheet, current availability status, and showroom location.

### 3.3. Lead Management & Smart Matching

- **Lead Capture Form:**
  - Customer Name & Contact Phone Number (WhatsApp-enabled validation)
  - Location / Address
  - Vehicle of Interest (e.g., "2020–2022 Hyundai Creta Diesel Auto")
  - Referral Source (Walk-in, Social Media, Call, Referral)
- **Chronological Lead View:** Inquiries are displayed in real-time with the most recent leads on top.
- **Intelligent Auto-Match Notifications:**
  - When a new car matching an open lead's criteria is added to the inventory, a persistent alert banner appears on salesmen dashboards until acknowledged.
- **1-Click WhatsApp Vehicle Share:**
  - Inside each Lead record or matching vehicle card, salesmen have a dedicated WhatsApp Share Icon.
  - Tapping this triggers direct WhatsApp sharing to the customer's phone number with a pre-formatted, professional breakdown: vehicle specs, price, condition summary, and direct photo previews/links.

### 3.4. Test Drive & Vehicle Tracking System

- **Log Out (Initiate Drive):**
  - Select vehicle from inventory.
  - Enter departure odometer reading (Mileage Out).
  - System records Time Out and assigned salesman.
  - Car status changes to "On Test Drive" across all showroom tablets.
- **Log In (Return Drive):**
  - Tap the active test drive entry.
  - Enter return odometer reading (Mileage In).
  - System records Time In and auto-calculates total kilometers driven.
  - Car status instantly switches back to "Available".

### 3.5. Secure Admin Panel (PIN-Protected)

Access to inventory modification, administrative analytics, and confidential ownership classification is protected by a secure 6-Digit PIN.

```
[ Enter 6-Digit Admin PIN ] ──(Success)──► Admin Dashboard & Management
           │
     (Forgot PIN?)
           ▼
[ Send OTP to Admin Phone via SMS ] ──► [ Verify OTP ] ──► [ Set New 6-Digit PIN ]
```

#### A. Secure PIN Reset via Firebase Phone OTP

- Admin clicks "Forgot PIN".
- System looks up the verified admin phone number stored in the secure cloud configuration.
- An automated 6-digit SMS OTP is dispatched via Firebase Phone Authentication.
- Upon successful OTP entry, the admin is prompted to set and confirm a new 6-digit PIN.

#### B. 2-Step "Add Vehicle" Workflow

- **Step 1: Vehicle Specifications & Ownership Classification**
  - Ownership Type Selector (Admin-Only field):
    - [ Dealership Owned ] vs [ Park & Sale (Consignment) ]
    - Confidentiality Rule: This selector and its value are strictly hidden from standard sales screens.
  - Predictive Auto-Fill for Brand and Model (reduces typing errors).
  - Year of Manufacture, Odometer (Mileage), Fuel Type (Petrol, Diesel, EV, Hybrid, CNG).
  - Transmission Quick-Select: [ Manual ] [ Automatic ] [ AMT ]
  - Owner Count (1st Owner, 2nd Owner, etc.).
  - Detailed vehicle condition description.
  - [ Next Button ]
- **Step 2: Media & Publishing**
  - Up to 10 High-Resolution Photos (Direct Camera capture or Gallery selection).
  - Reorder/Delete photo previews.
  - [ Done / Publish Button ]: Encrypts record locally and queues cloud upload.

#### C. Admin Inventory Classification & Metrics Dashboard

- **Real-Time Stock Analytics:** A dedicated, confidential statistics card on the Admin Dashboard displaying:
  - Total Vehicles in Stock
  - Total Dealership-Owned Vehicles Count
  - Total Park & Sale (Consignment) Vehicles Count
- **Classified Inventory Filter / Drill-Down:** Admin can tap on the respective metric card to instantly view and manage:
  - Detailed listing of all "Owned Vehicles"
  - Detailed listing of all "Park & Sale Vehicles"

## 4. Feature Matrix Overview

| Module                    | Features Included                                                     | Offline Support         | Multi-Device Sync     |
| :------------------------ | :-------------------------------------------------------------------- | :---------------------- | :-------------------- |
| **Onboarding**            | Animated Splash, Auto-auth, Local Session Recovery                    | Yes                     | N/A                   |
| **Inventory Search**      | Smart Filters, Spec Sheets, Multi-Photo Gallery, Live Status          | Yes                     | Yes                   |
| **Lead Management**       | Lead Ingestion, Recent-First sorting, Smart Match alerts              | Yes                     | Yes                   |
| **WhatsApp Direct Share** | 1-Click share car specs + photos directly to Lead's WhatsApp number   | Yes (Generates payload) | Yes                   |
| **Test Drive Tracking**   | Log Out/In timestamps, Mileage calculations, Status broadcasting      | Yes                     | Yes                   |
| **Admin Security**        | 6-Digit PIN, Firebase Phone OTP Reset flow                            | PIN: Local / OTP: Cloud | Yes                   |
| **Add/Edit Vehicle Wizard** | 2-Step wizard, 10 Photos, Ownership classification selector         | Yes                     | Yes                   |
| **Stock Classification**  | Admin-only metrics & lists for **Owned** vs. **Park & Sale** cars     | Yes                     | Yes (Restricted Role) |

## 5. Technology Stack Specifications

- **Frontend Framework:** Flutter (Dart) — High performance, responsive layout optimized for all Android tablet aspect ratios.
- **Cloud Infrastructure:** Google Firebase
  - Cloud Firestore: Real-time multi-tenant database with role-based security rules.
  - Firebase Storage: Scalable, high-res cloud vehicle image hosting.
  - Firebase Auth: Automated SMS Gateway for PIN recovery.
- **Third-Party Integration:** WhatsApp Deep Linking API (for direct lead message sharing).
- **Local Caching Engine:** Hive / Isar Local Storage (ultra-fast NoSQL binary storage engine for offline-first reliability).
- **Sync Engine:** Bidirectional conflict-free synchronization mechanism.

## 6. Implementation Stages & Next Steps

1. **Phase 1: UI/UX & Local Database Implementation**
   - Sales Dashboard, Lead capture forms, 2-step Add Vehicle wizard, and local offline schema.
2. **Phase 2: Firebase Integration & Offline-to-Cloud Sync Engine**
   - Two-way data sync between all showroom tablets, cloud image compression, and real-time updates.
3. **Phase 3: Security, OTP Reset Flow, WhatsApp Sharing & Ownership Module**
   - Admin PIN verification, SMS OTP recovery, WhatsApp lead share trigger, and confidential Owned vs. Park & Sale analytics.
4. **Phase 4: Field Testing & Deployment**
   - Showroom staging, offline-stress testing on physical tablets, and production rollout.
