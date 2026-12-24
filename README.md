# Skillora

Salesforce-based developer project management system featuring skill-based matching, automated FCFS team allocation, developer management, task tracking, email notifications, and interactive dashboards built with Apex and Lightning Web Components (LWC).

## Intelligent Developer Project Management & Team Allocation System

A Salesforce-native SaaS platform that connects developers with software projects using **weighted skill matching**, **transaction-safe First Come, First Served (FCFS) allocation**, **automated availability management**, **email notification workflows**, and the **Skillora AI Assistant**.

## Key Features

- **Unified SaaS App Shell (`skilloraAppShell`):** Modern sidebar workspace with Admin Console ↔ Developer Portal switching, responsive layout, directories, Skill Matching Hub, and Org/AI Health Settings.
- **Executive Admin Dashboard (`skilloraDashboard`):** 12 live KPIs, interactive SVG Availability & Project Status donut charts, 6-month project creation column chart, Skills Distribution (supply vs. demand), Upcoming Deadlines, Top-Rated Developers, Recent Activities, and Team Allocation bars.
- **Developer Portal (`skilloraDeveloperPortal`):** Self-service profile with SVG Profile Completion Ring & checklist, Edit Profile modal, My Skills CRUD, skill-matched available projects with one-click Apply, application history, ongoing/completed projects, tasks updater, and scoped notifications.
- **Skills & Developer Skills Management (`skilloraSkillManager`, `skilloraDeveloperSkillManager`):** Duplicate-protected CRUD, category & availability filtering, usage counts, safe deletion guard, pagination, and Grouped-by-Skill availability matrix.
- **Skillora AI Assistant (`skilloraAiAssistant`):** Floating & Utility Bar AI assistant grounded in real Salesforce records (`with sharing` + role-based security checks) with an optional pluggable Named Credential hook (`Skillora_AI_Setting__mdt`) for external LLMs — **zero API keys stored in code**.
- **Core Automation Preserved:**
  - Auto-generated unique Developer IDs (`DEV-XXXX`)
  - Weighted Skill Matching (`SkilloraMatchingController`)
  - Transaction-safe FCFS allocation with `FOR UPDATE` locking (`SkilloraProjectAllocationHandler`)
  - Automatic `Team__c` / `Team_Member__c` creation & capacity enforcement
  - Deadline-based availability restoration via Scheduled Apex (`SkilloraAvailabilityScheduler` / `SkilloraAvailabilityBatch`)
  - Deduplicated email notifications (`ProjectSkillTrigger`, `DeveloperSkillTrigger`, `Email_Log__c`)

## Repository Structure

```text
.
├── SkilloraProject/          # Salesforce DX project (Apex, Triggers, LWCs, Objects, PermSets, FlexiPages)
│   └── force-app/main/default/
├── Skillora_Deliverables/    # MCA Project Report (DOCX/PDF), SRS, Presentation, Audit & Diagrams
├── .env.example              # Safe environment variable template (no secrets)
└── .gitignore                # Excludes .env, .sf/, .sfdx/, backups, and caches
```

## Setup & Deployment

1. **Copy environment template:**
   ```bash
   cp .env.example .env
   ```
   Fill in your local non-secret settings (never commit `.env`).
2. **Authenticate to your Salesforce org:**
   ```bash
   sf org login web --alias NewOrg
   ```
3. **Deploy metadata:**
   ```bash
   cd SkilloraProject
   sf project deploy start --source-dir force-app --target-org NewOrg --wait 30
   ```
4. **Assign Permission Set:** Assign `Skillora_Admin`, `Skillora_Project_Manager`, or `Skillora_Developer` to users.
5. **Run Apex Tests:**
   ```bash
   sf apex run test --target-org NewOrg --test-level RunLocalTests --result-format human --wait 15
   ```

## Security Notice

- Real credentials, tokens, `.env`, `.sf/`, `.sfdx/`, and local backup directories are excluded via `.gitignore`.
- External LLM integrations use **Salesforce Named Credentials** referenced from `Skillora_AI_Setting__mdt` — never hardcode secrets in Apex or LWC JavaScript.

## Academic Project Details

- **Course:** Master of Computer Applications (MCA) — Session 2026–2027
- **Institution:** KIET Deemed to be University, Ghaziabad
- **Team:** Shreyans Sharma, Shubham Awasthi, Shashank Chaturvedi
- **Supervisors:** Ms. Riya Rai (Assistant Professor), Ms. Monika Varshney (Assistant Professor)
