# Skillora — Live Project Demonstration Script (13 Steps)

**Platform:** Salesforce Lightning Experience (`Skillora` App)  
**Org Alias:** `NewOrg` (`sshreyans75@playful-raccoon-vyc01v.com`)  
**Admin Email:** `sshreyans75@gmail.com`  

---

### Step 1: Create a Developer
1. Open the **Skillora** app from the App Launcher.
2. Click **+ Add Developer** on the Skillora Home Dashboard (or open the **Developers** tab -> **New**).
3. Enter:
   - **Developer Name:** `Demo Dev Alpha`
   - **Email:** *(your real email, e.g. `sshreyans75@gmail.com`)*
   - **Experience Level:** `Advanced`
   - **Years of Experience:** `4`
   - **Rating:** `4.8`
   - Leave **Profile Status** & **Availability** blank (or default) to showcase automatic defaults.
4. Click **Save**.

### Step 2: Show Automatically Generated Developer ID
- On the saved Developer record, point out:
  - **Developer ID:** automatically generated `DEV-XXXX` (AutoNumber format `DEV-{0000}`).
  - **Profile Status:** defaulted to `Active`.
  - **Availability:** defaulted to `Available`.
  - All existing developers (`DEV-0001` through `DEV-0035`) are preserved.

### Step 3: Add Developer Skills and Experience
1. Open the **Related** tab on `Demo Dev Alpha`.
2. Under **Developer Skills**, click **New**.
3. Select Skill **`Apex`**, Experience Level **`Advanced`**, Years of Experience **`4`**, check **Certified**, and click **Save**.
4. *(Optional)* Add a second skill **`Java`** (`Intermediate`, `3` years) and save.
5. Repeat Steps 1–3 briefly (or reuse two existing available developers with `Apex` skill) so you have 3 eligible applicants for Step 6.

### Step 4: Create a Project with Required Skills, Team Size, and Deadline
1. Go to **Projects** -> **New** (or click **+ Create Project** on the Skillora Home Dashboard).
2. Enter:
   - **Project Name:** `Skillora Demo Cloud Portal`
   - **Category:** `Salesforce`
   - **Priority:** `High`
   - **Team Size:** `2` *(so the 3rd applicant will demonstrate capacity rejection!)*
   - **Start Date:** Today
   - **Deadline:** Today + 15 days
   - **Status:** `Draft` *(switch to `Open` after adding required skills so notifications fire accurately!)*
3. Click **Save**.
4. On the **Related** tab -> **Project Skills** -> **New**:
   - Skill: `Apex`, Required Level: `Intermediate`, Minimum Experience: `2`, Priority: `High`, Weight: `100` -> **Save**.
5. Change project **Status** from `Draft` to **`Open`** -> **Save**.
   - Explain: `ProjectTrigger` bulkifies and invokes `SkilloraProjectEmailHandler.sendProjectNotifications`, notifying **only** Active, Available, skill-matched developers (plus admin summary to `sshreyans75@gmail.com`).

### Step 5: Show Eligible Developers and Match Scores
- Open Developer Console -> Query / Execute Anonymous (or LWC / test):
  ```apex
  for (SkilloraMatchingController.DeveloperMatch m :
       SkilloraMatchingController.getMatches('<PROJECT_ID>')) {
      System.debug(m.developerCode + ' | ' + m.developerName +
          ' | Score=' + m.matchScore + '% | Eligible=' + m.isEligible +
          ' | Reason=' + m.ineligibilityReason);
  }
  ```
- Highlight:
  - Results sorted **descending by Match Score**.
  - Certified/experienced developers score higher.
  - Developers with **0 matched skills** score **`0%`** (no false bonus) and are marked **ineligible**.
  - Inactive, Unavailable, or developers assigned to another ongoing project are marked **ineligible** with clear reasons.

### Step 6: Apply for the Project Using Multiple Developers
1. Go to **Applications** -> **New** (or submit via `SkilloraApplicationController.applyToProject`).
2. Submit applications in order:
   - **Applicant 1:** Eligible Dev A (earliest timestamp)
   - **Applicant 2:** Eligible Dev B (second timestamp)
   - **Applicant 3:** Eligible Dev C (even if higher rating — third timestamp!)
3. *(Bonus test)* Try submitting a **duplicate application** for Dev A -> system blocks it with:
   `Duplicate application: This developer has already applied to this project.`

### Step 7: Demonstrate FCFS Allocation
- Explain how `ApplicationTrigger` + `SkilloraProjectAllocationHandler` executes:
  1. `before insert` stamps `Submission_Timestamp__c` and blocks duplicates.
  2. `after insert` acquires **deadlock-free sorted `FOR UPDATE` row locks** on both `Project__c` and `Developer__c`.
  3. Processes applications strictly by `Submission_Timestamp__c ASC, CreatedDate ASC, Id ASC`.
  4. Validates all 7 checks (Project Open, Dev Active, Dev Available, No Ongoing Project, Skill Eligibility, No Duplicate Member, Capacity).

### Step 8: Show Accepted and Rejected Applications
- Open the **Applications** related list on `Skillora Demo Cloud Portal`:
  - **Applicant 1 & 2:** Status = **`Accepted`**, Match Score populated.
  - **Applicant 3:** Status = **`Rejected`**, **Rejection Reason** = `Project team has already reached full capacity (2).`
  - **Project Status:** automatically transitioned to **`Claimed`**!

### Step 9: Show Automatic Team and Team Member Creation
- Open the **Related** tab on the project -> click the auto-created **Team** (`Skillora Demo Cloud Portal Team`):
  - **Status:** `Active` (because team reached full capacity)
  - **Team Lead:** Applicant 1 (`DEV-XXXX`)
  - **Formation Date:** Today's date
- Open **Team Members**:
  - Exactly **2** records (`TM-XXXX`), with **Joined Date** populated (bug fixed!), **Role** (`Team Lead` / `Backend Developer`), **Status** = `Active`, **Match Score**, and cross-object formulas **Developer ID** & **Project Name**.

### Step 10: Demonstrate Developer Availability Becoming Unavailable
- Open Applicant 1 and Applicant 2 Developer records:
  - Both now show **Availability = `Unavailable`**.
- Open Applicant 3 (rejected) Developer record:
  - Still shows **Availability = `Available`**.
- Explain: If Applicant 1 tries to apply to another project while this project is ongoing, allocation rejects them automatically with reason: `Developer is already assigned to another ongoing project.`

### Step 11: Demonstrate Deadline-Based Availability Restoration
- Option A (Instant via Project Completion): Change `Skillora Demo Cloud Portal` **Status** to **`Completed`** -> **Save**.
  - Refresh Applicant 1 & 2: both return to **`Available`** (unless they have another ongoing project!).
- Option B (Scheduled Apex Job): Show **Setup -> Scheduled Jobs**:
  - Job **`Skillora Daily Availability Refresh`** scheduled daily at **00:30 AM** (`0 30 0 * * ?`).
  - Or run immediately via Anonymous Apex: `Database.executeBatch(new SkilloraAvailabilityBatch(), 200);`

### Step 12: Verify Email Notifications
1. Open the **Email Logs** tab (or run `SELECT Name, Email_Type__c, Recipient__c, Subject__c, Status__c, Sent_At__c FROM Email_Log__c ORDER BY CreatedDate DESC LIMIT 20`).
2. Verify all 7 notification types + admin alerts to `sshreyans75@gmail.com`:
   - `Developer Registration` + `Admin - Developer Registration`
   - `Project Notification` + `Admin - Project Open`
   - `Application Submitted`
   - `Application Accepted` + `Admin - Application Accepted`
   - `Application Rejected`
   - `Team Allocation`
   - `Project Completed` + `Admin - Project Completed`
3. Check the inbox of `sshreyans75@gmail.com` to show live emails received (subject to Developer Edition daily email quota).

### Step 13: Show Reports and Dashboards
1. Open **Skillora Home** LWC Dashboard:
   - Point out live counts and **Most Demanded Skills** showing real `Project_Skill__c` counts (no longer `0`!).
2. Open **Skillora Projects** tab:
   - Demonstrate search and status filters (`Draft`, `Open`, `Team Formation`, `Claimed`, `In Progress`, `Completed`, `Cancelled`).
3. Open **Reports** -> **Skillora Reports** folder (6 reports):
   - Projects by Status, Developers by Availability, Applications by Status, Team Allocation, Skill Demand, Email Notification Logs.
4. Open **Dashboards** -> **Skillora Dashboards** -> **Skillora Executive Dashboard** (5 live charts!).
