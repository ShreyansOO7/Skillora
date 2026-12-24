import os
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from docx import Document
from docx.shared import Inches, Pt, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.enum.table import WD_TABLE_ALIGNMENT
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from pptx import Presentation
from pptx.util import Inches as PInches, Pt as PPt
from pptx.dml.color import RGBColor as PRGB
from pptx.enum.text import PP_ALIGN, MSO_ANCHOR
from pptx.enum.shapes import MSO_SHAPE

BASE = r"c:\Users\lenovo\Desktop\salesforce\Skillora_Deliverables"
DIAG = os.path.join(BASE, "diagrams")
os.makedirs(DIAG, exist_ok=True)

NAVY_HEX = "0F2942"
BLUE_HEX = "1E5AA8"
PURPLE_HEX = "6A3EB8"
TEAL_HEX = "0E7C7B"
GREEN_HEX = "15803D"
LIGHT_BG_HEX = "F1F5F9"
ALT_ROW_HEX = "F8FAFC"

NAVY = RGBColor(0x0F, 0x29, 0x42)
BLUE = RGBColor(0x1E, 0x5A, 0xA8)
GRAY = RGBColor(0x47, 0x55, 0x69)

PNAVY = PRGB(0x0F, 0x29, 0x42)
PBLUE = PRGB(0x1E, 0x5A, 0xA8)
PPURPLE = PRGB(0x6A, 0x3E, 0xB8)
PTEAL = PRGB(0x0E, 0x7C, 0x7B)
PGREEN = PRGB(0x15, 0x80, 0x3D)
PAMBER = PRGB(0xD9, 0x77, 0x06)
PGRAY = PRGB(0x47, 0x55, 0x69)
PLIGHT = PRGB(0xF1, 0xF5, 0xF9)
PWHITE = PRGB(0xFF, 0xFF, 0xFF)
PDARKTEXT = PRGB(0x1E, 0x29, 0x3B)

# Verified Salesforce Apex test results (Run ID: 707hg00000DYZSR)
COVERAGE_DATA = [
    ("ApplicationTrigger", 100),
    ("DeveloperTrigger", 100),
    ("SkilloraAvailabilityBatch", 100),
    ("SkilloraDeveloperTriggerHandler", 98),
    ("ProjectTrigger", 96),
    ("SkilloraApplicationHandler", 93),
    ("SkilloraProjectAllocationHandler", 93),
    ("SkilloraMatchingController", 92),
    ("SkilloraApplicationController", 90),
    ("SkilloraAvailabilityService", 90),
    ("SkilloraEmailNotification", 90),
    ("SkilloraTeamController", 90),
    ("SkilloraDashboardController", 89),
    ("SkilloraAvailabilityScheduler", 88),
    ("SkilloraProjectEmailHandler", 88),
    ("SkilloraProjectController", 87),
    ("SkilloraTaskController", 82),
]

TEST_RESULTS = [
    ("SkilloraDeveloperTriggerTest", "testDeveloperRegistrationDefaultsAndUniqueId", "Pass", "450 ms"),
    ("SkilloraDeveloperTriggerTest", "testDeveloperWithoutEmailDoesNotFail", "Pass", "77 ms"),
    ("SkilloraEmailNotificationTest", "testBulkEmailDeduplicationAndSkippedInvalidAddresses", "Pass", "434 ms"),
    ("SkilloraEmailNotificationTest", "testProjectOpenNotifiesOnlyEligibleMatchedDevelopers", "Pass", "654 ms"),
    ("SkilloraControllersTest", "testInvalidInputsAndValidationRules", "Pass", "33 ms"),
    ("SkilloraControllersTest", "testProjectDashboardTaskTeamAndApplicationControllers", "Pass", "1438 ms"),
    ("SkilloraAllocationTest", "testBulkCapacityProtectionOnSameProject", "Pass", "2009 ms"),
    ("SkilloraAllocationTest", "testDuplicateApplicationAndTeamMemberPrevention", "Pass", "656 ms"),
    ("SkilloraAllocationTest", "testFCFSPriorityCapacityAndTeamCreation", "Pass", "1115 ms"),
    ("SkilloraAllocationTest", "testInactiveUnavailableOngoingAndSkillMismatchRejection", "Pass", "1057 ms"),
    ("SkilloraAllocationTest", "testSimultaneousSameDeveloperTwoProjectsOnlyAcceptsOne", "Pass", "680 ms"),
    ("SkilloraAvailabilitySchedulerTest", "testDeadlineRestorationAndMultipleOngoingProjects", "Pass", "867 ms"),
    ("SkilloraAvailabilitySchedulerTest", "testProjectCompletionRefreshesAvailabilityAndNotifies", "Pass", "739 ms"),
    ("SkilloraAvailabilitySchedulerTest", "testSchedulerSchedulesAndRuns", "Pass", "125 ms"),
    ("SkilloraMatchingControllerTest", "testGetMatchesNullOrNoSkills", "Pass", "128 ms"),
    ("SkilloraMatchingControllerTest", "testSkillMatchingScoringOrderingAndEligibility", "Pass", "810 ms"),
]

# ------------------------------------------------------------------
# 1. Generate Verified Code Coverage Chart
# ------------------------------------------------------------------
def generate_coverage_chart():
    names = [x[0] for x in reversed(COVERAGE_DATA)]
    vals = [x[1] for x in reversed(COVERAGE_DATA)]
    colors = ["#15803D" if v >= 90 else "#1E5AA8" for v in vals]

    fig, ax = plt.subplots(figsize=(10.5, 6.0), dpi=200)
    fig.patch.set_facecolor("white")
    bars = ax.barh(names, vals, color=colors, height=0.68, edgecolor="none")
    ax.axvline(75, color="#DC2626", linestyle="--", linewidth=1.4, label="Salesforce Minimum (75%)")
    ax.set_xlim(0, 112)
    ax.set_xlabel("Apex Code Coverage (%)", fontsize=10, fontweight="bold", color="#0F2942")
    ax.set_title("Skillora — Verified Apex Code Coverage by Component\n(Test Run ID: 707hg00000DYZSR  •  16/16 Tests Passed  •  100% Pass Rate)",
                 fontsize=12.5, fontweight="bold", color="#0F2942", pad=12)
    for bar, v in zip(bars, vals):
        ax.text(v + 1.2, bar.get_y() + bar.get_height() / 2, f"{v}%",
                va="center", ha="left", fontsize=8.5, fontweight="bold", color="#0F2942")
    ax.tick_params(axis='y', labelsize=8.5, colors="#1E293B")
    ax.spines['top'].set_visible(False)
    ax.spines['right'].set_visible(False)
    ax.spines['left'].set_color("#CBD5E1")
    ax.spines['bottom'].set_color("#CBD5E1")
    ax.grid(axis='x', linestyle=':', alpha=0.5, color="#CBD5E1")
    ax.legend(loc="lower right", frameon=True, fontsize=8.5)
    fig.tight_layout()
    out = os.path.join(DIAG, "test_coverage.png")
    fig.savefig(out, bbox_inches="tight", pad_inches=0.15)
    plt.close(fig)
    return out


# ------------------------------------------------------------------
# 2. Build Skillora_SRS.docx
# ------------------------------------------------------------------
def set_cell_shading(cell, fill_hex):
    tcPr = cell._tc.get_or_add_tcPr()
    shd = OxmlElement('w:shd')
    shd.set(qn('w:fill'), fill_hex)
    tcPr.append(shd)


def add_styled_table(doc, headers, rows, col_widths=None):
    table = doc.add_table(rows=1, cols=len(headers))
    table.style = 'Table Grid'
    table.alignment = WD_TABLE_ALIGNMENT.CENTER
    hdr_cells = table.rows[0].cells
    for i, h in enumerate(headers):
        hdr_cells[i].text = h
        set_cell_shading(hdr_cells[i], NAVY_HEX)
        for p in hdr_cells[i].paragraphs:
            for r in p.runs:
                r.bold = True
                r.font.size = Pt(9)
                r.font.color.rgb = RGBColor(0xFF, 0xFF, 0xFF)
    for r_idx, row in enumerate(rows):
        cells = table.add_row().cells
        bg = ALT_ROW_HEX if r_idx % 2 == 1 else "FFFFFF"
        for i, val in enumerate(row):
            cells[i].text = str(val)
            set_cell_shading(cells[i], bg)
            for p in cells[i].paragraphs:
                p.paragraph_format.space_before = Pt(2)
                p.paragraph_format.space_after = Pt(2)
                for r in p.runs:
                    r.font.size = Pt(8.5)
                    r.font.color.rgb = RGBColor(0x1E, 0x29, 0x3B)
    if col_widths:
        for i, w in enumerate(col_widths):
            for row in table.rows:
                row.cells[i].width = Inches(w)
    doc.add_paragraph()


def add_h1(doc, text):
    p = doc.add_heading(text, level=1)
    for r in p.runs:
        r.font.color.rgb = NAVY
        r.font.size = Pt(15)
        r.bold = True
    p.paragraph_format.space_before = Pt(12)
    p.paragraph_format.space_after = Pt(4)
    return p


def add_h2(doc, text):
    p = doc.add_heading(text, level=2)
    for r in p.runs:
        r.font.color.rgb = BLUE
        r.font.size = Pt(12)
        r.bold = True
    p.paragraph_format.space_before = Pt(8)
    p.paragraph_format.space_after = Pt(3)
    return p


def add_body(doc, text):
    p = doc.add_paragraph(text)
    p.paragraph_format.space_after = Pt(4)
    p.paragraph_format.line_spacing = 1.15
    for r in p.runs:
        r.font.size = Pt(10)
        r.font.color.rgb = RGBColor(0x1E, 0x29, 0x3B)
    return p


def add_bullets(doc, items):
    for item in items:
        p = doc.add_paragraph(item, style='List Bullet')
        p.paragraph_format.space_after = Pt(2)
        for r in p.runs:
            r.font.size = Pt(9.5)
            r.font.color.rgb = RGBColor(0x1E, 0x29, 0x3B)


def add_figure(doc, filename, caption, width=6.4):
    path = os.path.join(DIAG, filename)
    if os.path.exists(path):
        p = doc.add_paragraph()
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        p.add_run().add_picture(path, width=Inches(width))
        cap = doc.add_paragraph(caption)
        cap.alignment = WD_ALIGN_PARAGRAPH.CENTER
        cap.paragraph_format.space_after = Pt(8)
        for r in cap.runs:
            r.italic = True
            r.font.size = Pt(8.5)
            r.font.color.rgb = GRAY


def build_srs_docx():
    doc = Document()
    for section in doc.sections:
        section.top_margin = Inches(0.75)
        section.bottom_margin = Inches(0.7)
        section.left_margin = Inches(0.75)
        section.right_margin = Inches(0.75)
        hdr = section.header.paragraphs[0]
        hdr.text = "SKILLORA — Software Requirements Specification (SRS)"
        hdr.alignment = WD_ALIGN_PARAGRAPH.RIGHT
        for r in hdr.runs:
            r.font.size = Pt(8)
            r.font.color.rgb = GRAY
        ftr = section.footer.paragraphs[0]
        ftr.text = "Salesforce Developer Project Management & Team Allocation Platform  |  Admin: sshreyans75@gmail.com"
        ftr.alignment = WD_ALIGN_PARAGRAPH.CENTER
        for r in ftr.runs:
            r.font.size = Pt(8)
            r.font.color.rgb = GRAY

    # COVER PAGE
    for _ in range(4):
        doc.add_paragraph()
    p_tag = doc.add_paragraph("SOFTWARE REQUIREMENTS SPECIFICATION (SRS)")
    p_tag.alignment = WD_ALIGN_PARAGRAPH.CENTER
    for r in p_tag.runs:
        r.bold = True
        r.font.size = Pt(12)
        r.font.color.rgb = BLUE

    p_title = doc.add_paragraph("SKILLORA")
    p_title.alignment = WD_ALIGN_PARAGRAPH.CENTER
    for r in p_title.runs:
        r.bold = True
        r.font.size = Pt(40)
        r.font.color.rgb = NAVY

    p_sub = doc.add_paragraph("Salesforce-Based Intelligent Developer Project Management\nand Team Allocation Platform")
    p_sub.alignment = WD_ALIGN_PARAGRAPH.CENTER
    for r in p_sub.runs:
        r.font.size = Pt(15)
        r.font.color.rgb = RGBColor(0x33, 0x41, 0x55)

    doc.add_paragraph()
    add_styled_table(doc, ["Document Attribute", "Details"], [
        ["Project Name", "Skillora (Existing Salesforce Org Enhancement)"],
        ["Version", "2.0 — Final Production & Academic Demonstration Release"],
        ["Platform / API", "Salesforce Lightning Platform (API v67.0 / Winter '27)"],
        ["Salesforce Org ID", "00Dhg000000skFdEAI (Alias: NewOrg)"],
        ["Primary Admin Email", "sshreyans75@gmail.com"],
        ["Date", "December 2026"],
        ["Apex Test Result", "16 / 16 Passed (100% Pass Rate, Run ID: 707hg00000DYZSR)"],
        ["Skillora Code Coverage", "82% – 100% across all 17 Skillora Apex classes & triggers"],
    ], [2.4, 4.2])
    doc.add_page_break()

    # 1. Introduction
    add_h1(doc, "1. Introduction")
    add_body(doc, "Skillora is a cloud-native Salesforce platform designed to streamline software project staffing by intelligently connecting developers with projects based on verified skills, proficiency levels, experience, availability, and profile status. Built using Salesforce Lightning Experience, Apex, Lightning Web Components (LWC), Record-Triggered Flows, Scheduled/Batch Apex, and declarative security controls, Skillora eliminates manual spreadsheets and unfair allocation bottlenecks.")

    # 2. Purpose
    add_h1(doc, "2. Purpose")
    add_body(doc, "This Software Requirements Specification (SRS) formally defines the functional, non-functional, architectural, security, algorithmic, and testing requirements of the enhanced Skillora platform. It serves as the authoritative technical blueprint for academic evaluation, final project demonstration, and future maintenance.")

    # 3. Scope
    add_h1(doc, "3. Scope")
    add_bullets(doc, [
        "Developer profile lifecycle management with automated unique Developer IDs (DEV-0000) and default statuses.",
        "Project creation, required skill definition, validation rules, and cross-object deadline tracking.",
        "Weighted skill-based developer matching returning ranked eligibility and match percentages.",
        "Transaction-safe First-Come, First-Served (FCFS) application processing with deadlock-free row locking.",
        "Automated Team__c and Team_Member__c creation with strict capacity and duplicate protection.",
        "Automated developer availability locking and daily Scheduled/Batch Apex deadline-based restoration.",
        "Template-based automated email notifications (7 types + admin summaries) with Email_Log__c auditing.",
        "Role-based Salesforce security (OWD, Role Hierarchy, Permission Sets, Sharing Rules, FLS).",
        "Operational analytics through LWC dashboards, 6 custom reports, and a 5-chart executive dashboard.",
    ])

    # 4. Problem Statement
    add_h1(doc, "4. Problem Statement")
    add_body(doc, "Software teams and academic departments often assign developers to projects manually via emails and spreadsheets. This causes skill mismatches, double-booking of busy developers, race conditions when multiple applicants claim limited team slots, stale availability records after deadlines expire, and poor visibility into application decisions and project progress.")

    # 5. Existing System vs 6. Proposed System
    add_h1(doc, "5. Existing System (Pre-Enhancement Audit)")
    add_body(doc, "The initial Skillora org had 9 custom objects and 11 Apex classes, but auditing revealed critical defects: SOQL queries and sendEmail calls inside loops; dynamic field-label lookups causing NULL Joined_Date__c on team members and missed skill proficiency fields; a +5 availability bonus awarded even when zero skills matched; missing ongoing-project conflict checks; missing DeveloperTrigger and Scheduled Apex; invalid hardcoded role values ('Developer'); no deduplication or email logging; no Skillora security metadata; zero test classes; and zero reports or dashboards.")

    add_h1(doc, "6. Proposed System (Enhanced Skillora)")
    add_body(doc, "The enhanced Skillora platform preserves all 9 existing custom objects and all existing records while eliminating every audited defect. It introduces deadlock-free FOR UPDATE locking on both Project__c and Developer__c, strongly typed API queries, accurate weighted matching, automated team provisioning, daily batch availability restoration, 7 Classic Email Templates with Email_Log__c audit logging, enterprise security metadata, 6 reports, an executive dashboard, and a 16-test Apex suite achieving 100% pass rate.")

    # 7. Functional Requirements
    add_h1(doc, "7. Functional Requirements")
    add_styled_table(doc, ["ID", "Module", "Requirement Description", "Implementation"], [
        ["FR-01", "Developer ID", "Auto-generate unique DEV-XXXX ID preserving existing records.", "Developer__c.Developer_ID__c (AutoNumber)"],
        ["FR-02", "Registration", "Default Profile=Active, Availability=Available; send welcome & admin email.", "DeveloperTrigger + Handler"],
        ["FR-03", "Project Mgmt", "Support name, description, required skills, team size (1-50), deadline, status.", "Project__c + Validation Rules + Controller"],
        ["FR-04", "Skill Matching", "Rank developers by weighted skill proficiency, exp, cert, availability & status.", "SkilloraMatchingController (bulkified)"],
        ["FR-05", "FCFS Allocation", "Sort by Submission_Timestamp__c ASC; lock rows; enforce all 7 eligibility rules.", "SkilloraProjectAllocationHandler"],
        ["FR-06", "Anti-Duplicate", "Block duplicate applications and duplicate team memberships.", "before insert + Handler Set guards"],
        ["FR-07", "Team Creation", "Create/reuse Team__c & create Team_Member__c up to capacity.", "SkilloraApplicationHandler"],
        ["FR-08", "Availability", "Set Unavailable on assignment; restore Available after deadline if 0 ongoing.", "SkilloraAvailabilityService + Scheduler/Batch"],
        ["FR-09", "Email System", "7 templates + admin alerts to sshreyans75@gmail.com + dedup + Email_Log__c.", "SkilloraEmailNotification"],
        ["FR-10", "Security", "OWD, Role Hierarchy, 3 Permission Sets, Sharing Rules, FLS.", "Roles + PermSets + SharingRules"],
        ["FR-11", "Analytics", "LWC dashboard with real skill demand, 6 reports, 5-chart exec dashboard.", "DashboardController + Reports/Dashboard"],
    ], [0.65, 1.15, 2.9, 1.9])

    # 8. Non-Functional Requirements
    add_h1(doc, "8. Non-Functional Requirements")
    add_bullets(doc, [
        "Performance & Governor Limits: 100% bulkified Apex; zero SOQL/DML/email calls inside loops.",
        "Reliability & Concurrency: Sorted FOR UPDATE locking guarantees deadlock-free capacity enforcement.",
        "Security & Privacy: Least-privilege access via Private/Public Read Only OWDs, Role Hierarchy, and Permission Sets.",
        "Auditability: Every automated email attempt is logged in Email_Log__c with status (Sent/Failed/Skipped).",
        "Maintainability: Modular handler/service separation, direct API names, and comprehensive unit tests (82%-100%).",
        "Usability: Modern Lightning Experience UI with LWC dashboard, searchable project list, and clear error messages.",
    ])

    # 9. User Roles
    add_h1(doc, "9. User Roles")
    add_styled_table(doc, ["Role", "Hierarchy Level", "Responsibilities", "Permission Set"], [
        ["System Administrator", "Org Admin", "Full platform configuration, user/security mgmt, email logs, scheduled jobs.", "Skillora_Admin"],
        ["Skillora Director", "Top Skillora Role", "Oversees all projects, teams, managers, and analytics (inherits PM access).", "Skillora_Project_Manager / Admin"],
        ["Skillora Project Manager", "Under Director", "Creates projects & required skills, reviews applications, manages teams & tasks.", "Skillora_Project_Manager"],
        ["Skillora Developer", "Under PM", "Maintains skills, browses open projects, applies (FCFS), updates assigned tasks.", "Skillora_Developer"],
    ], [1.6, 1.25, 2.35, 1.4])

    # 10. Software and Hardware Requirements
    add_h1(doc, "10. Software and Hardware Requirements")
    add_styled_table(doc, ["Category", "Requirement"], [
        ["Cloud Platform", "Salesforce Developer Edition / Enterprise Org (API v67.0+, Lightning Experience)"],
        ["Development Tools", "VS Code, Salesforce CLI (sf v2.142.7+), Apex, LWC, SOQL, Flow Builder"],
        ["Documentation Tools", "Python 3.14 (python-docx, python-pptx, matplotlib, Pillow), Microsoft Edge Headless"],
        ["Client Browser", "Latest Google Chrome, Microsoft Edge, or Mozilla Firefox"],
        ["Hardware (Client)", "Dual-core CPU or higher, 8 GB RAM recommended, stable internet connection"],
    ], [1.8, 4.8])

    # 11. System Architecture
    add_h1(doc, "11. System Architecture")
    add_body(doc, "Skillora follows a layered cloud-native Salesforce architecture separating Presentation (LWCs, Lightning Pages, Reports/Dashboards), Application & Automation (Triggers, Handlers, Matching Engine, FCFS Allocator, Scheduled Batch, Email Service, Auto-Complete Flow), and Data & Security (9 core objects + Email_Log__c, Formulas, OWDs, Roles, Permission Sets, Sharing Rules).")
    add_figure(doc, "architecture.png", "Figure 1: Skillora Layered Salesforce System Architecture")

    # 12 & 13. Data Model & Object Relationships
    add_h1(doc, "12. Salesforce Data Model")
    add_body(doc, "Skillora reuses all 9 existing custom objects with zero duplicates and introduces Email_Log__c strictly for email delivery audit logging.")
    add_styled_table(doc, ["Object API Name", "Name Field / AutoNumber", "OWD Sharing", "Key Purpose"], [
        ["Project__c", "Project Name (Text)", "Public Read Only", "Software project details, capacity, deadline, status, overdue formula."],
        ["Developer__c", "Developer Name (DEV-0000 ID)", "Private", "Developer profile, email, rating, status, availability."],
        ["Skill__c", "Skill Name (Text)", "ReadWrite", "Master catalog of technical skills and categories."],
        ["Developer_Skill__c", "DS-{0000}", "ControlledByParent", "Junction linking Developer & Skill with level, years, Certified__c."],
        ["Project_Skill__c", "PS-{0000}", "ControlledByParent", "Required skills per project with Required_Level, Min Exp, Weight."],
        ["Application__c", "APP-{0000}", "Private", "FCFS project applications with Submission_Timestamp & Rejection_Reason."],
        ["Team__c", "Team Name (Text)", "ControlledByParent", "Auto-created project team with Team_Lead, Status, Formation_Date."],
        ["Team_Member__c", "TM-{0000}", "ReadWrite", "Allocated developer roster with Role, Joined_Date, Match_Score."],
        ["Project_Task__c", "Task Name (Text)", "ControlledByParent", "Task execution tracking with auto-complete Flow at 100%."],
        ["Email_Log__c", "EL-{00000}", "ReadWrite", "Audit log of Sent, Failed, and Skipped automated emails."],
    ], [1.45, 1.45, 1.2, 2.5])

    add_h1(doc, "13. Object Relationships")
    add_figure(doc, "erd_data_model.png", "Figure 2: Skillora Entity-Relationship Diagram (ERD)", width=6.5)

    # 14. Use Case Diagram
    add_h1(doc, "14. Use Case Diagram")
    add_figure(doc, "use_case.png", "Figure 3: Skillora UML Use Case Diagram", width=6.3)

    # 15. Activity Diagram
    add_h1(doc, "15. Activity Diagram")
    add_figure(doc, "activity_diagram.png", "Figure 4: Skillora End-to-End Swimlane Activity Diagram", width=6.4)

    # 16. Data Flow Diagram
    add_h1(doc, "16. Data Flow Diagram (Level-1)")
    add_figure(doc, "dfd.png", "Figure 5: Skillora Level-1 Data Flow Diagram", width=6.4)

    # 17. FCFS Allocation Algorithm
    add_h1(doc, "17. FCFS Allocation Algorithm")
    add_body(doc, "Skillora separates eligibility (skill matching) from priority (FCFS arrival order). Applications are stamped with Submission_Timestamp__c in before insert, duplicates are blocked, and after insert locks both Project__c and Developer__c rows in sorted ID order using FOR UPDATE to prevent race conditions and deadlocks.")
    add_figure(doc, "fcfs_flow.png", "Figure 6: FCFS Allocation & Deadlock-Free Concurrency Locking Flowchart", width=6.4)

    # 18. Skill Matching Algorithm
    add_h1(doc, "18. Skill Matching Algorithm")
    add_bullets(doc, [
        "1. Load all Project_Skill__c records for the project; default Weight__c = 1 if blank/zero.",
        "2. Query Active Developer__c records, their Developer_Skill__c records, and ongoing assignments in bulk.",
        "3. For each required skill held by the developer: compute proficiency ratio (actual >= required: 1.0; diff -1: 0.75; diff -2: 0.50; else: 0.25).",
        "4. Apply experience factor: if Years_of_Experience__c < Minimum_Experience__c, multiply skill score by 0.75.",
        "5. Apply certification bonus: if Certified__c = true, add +0.05 (capped at 1.0).",
        "6. Base Score = (sum(weight * skillScore) / sum(weight)) * 100. Award +5 availability bonus ONLY when matchedSkills > 0 (capped at 100).",
        "7. Mark isEligible = true only if Active, Available, no other ongoing project, and matchedSkills > 0.",
        "8. Sort descending by matchScore, tie-break by Rating__c DESC, Years_of_Experience__c DESC.",
    ])

    # 19. Email Notification Workflow
    add_h1(doc, "19. Email Notification Workflow")
    add_body(doc, "All 7 notification types use deployable Classic Email Templates in unfiled$public with {{TOKEN}} merge substitution. Developer emails always read Developer__c.Email__c; admin summaries go to sshreyans75@gmail.com. Per-transaction deduplication keys prevent duplicate emails during trigger recursion, and Messaging.sendEmail(messages, false) safely captures delivery errors in Email_Log__c.")
    add_figure(doc, "email_workflow.png", "Figure 7: Skillora Automated Email Notification & Audit Workflow", width=6.4)

    # 20. Security Design
    add_h1(doc, "20. Security Design")
    add_styled_table(doc, ["Security Layer", "Configuration Implemented"], [
        ["Org-Wide Defaults (OWD)", "Project__c: Public Read Only | Developer__c: Private | Application__c: Private | Team__c, Project_Task__c, Project_Skill__c, Developer_Skill__c: ControlledByParent."],
        ["Role Hierarchy", "CEO -> Skillora_Director -> Skillora_Project_Manager -> Skillora_Developer."],
        ["Permission Sets", "Skillora_Admin (assigned to admin), Skillora_Project_Manager, Skillora_Developer."],
        ["Sharing Rules", "Share_Developer_With_PM (Read) and Share_Application_With_PM (Edit) targeting Role: Skillora_Project_Manager (Directors inherit via hierarchy)."],
        ["Object & FLS Security", "Explicit CRUD, View/Modify All (Admin only), Apex class access, and field-level permissions for all new formula and tracking fields."],
    ], [1.9, 4.7])

    # 21. Testing Strategy & Verified Results
    add_h1(doc, "21. Testing Strategy & Verified Results")
    add_body(doc, "All 6 test classes execute with SeeAllData=false using SkilloraTestDataFactory. Verified against NewOrg (Test Run ID: 707hg00000DYZSR): 16 tests executed, 16 passed (100%), 0 failed, execution time 11,272 ms. Every Skillora Apex class and trigger exceeds Salesforce's 75% minimum coverage (range: 82%–100%).")
    add_styled_table(doc, ["Test Class", "Test Method", "Result", "Time"], TEST_RESULTS, [2.1, 3.0, 0.7, 0.8])
    add_figure(doc, "test_coverage.png", "Figure 8: Verified Apex Code Coverage Across All 17 Skillora Components", width=6.4)

    # 22. Limitations
    add_h1(doc, "22. Limitations")
    add_bullets(doc, [
        "Salesforce Developer Edition imposes daily outbound external email quotas; live sends are recorded safely in Email_Log__c.",
        "Legacy unrelated practice classes in the org reduce Org-Wide Coverage metric (69%), though all Skillora code is 82%–100% covered.",
        "External developer self-service portal (Experience Cloud) is not yet enabled; developers currently interact internally via Lightning Experience.",
    ])

    # 23. Future Scope
    add_h1(doc, "23. Future Scope")
    add_bullets(doc, [
        "Experience Cloud (Community) portal for external developer self-registration and project browsing.",
        "Einstein AI / ML-based semantic skill matching and automated task effort estimation.",
        "Slack / Microsoft Teams webhook notifications complementing email alerts.",
        "Automated GitHub commit tracking linked to Project_Task__c completion percentages.",
        "Dedicated LWC Match Explorer embedded directly on Project__c record pages.",
    ])

    # 24. Conclusion
    add_h1(doc, "24. Conclusion")
    add_body(doc, "The enhanced Skillora platform successfully transforms an existing partial prototype into a reliable, secure, governor-limit-safe, and fully tested Salesforce enterprise application. With 100% passing unit tests (16/16), 82%–100% component coverage, deadlock-free FCFS allocation, automated team creation, scheduled deadline-based availability restoration, audited email automation, role-based security, and executive analytics, Skillora is fully ready for final academic demonstration.")

    out_path = os.path.join(BASE, "Skillora_SRS.docx")
    doc.save(out_path)
    return out_path


# ------------------------------------------------------------------
# 3. Build Styled HTML -> Skillora_SRS.pdf via Edge Headless
# ------------------------------------------------------------------
def build_srs_pdf():
    def img_uri(fname):
        return "file:///" + os.path.join(DIAG, fname).replace("\\", "/")

    cov_rows_html = "".join(
        f"<tr><td><code>{n}</code></td><td style='text-align:right;font-weight:bold;color:{'#15803D' if v>=90 else '#1E5AA8'}'>{v}%</td></tr>"
        for n, v in COVERAGE_DATA
    )
    test_rows_html = "".join(
        f"<tr><td><code>{c}</code></td><td><code>{m}</code></td><td class='pass'>{r}</td><td>{t}</td></tr>"
        for c, m, r, t in TEST_RESULTS
    )

    html = f"""<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<title>Skillora SRS</title>
<style>
  @page {{ size: A4; margin: 16mm 15mm 16mm 15mm; }}
  body {{ font-family: 'Segoe UI', Arial, sans-serif; color: #1E293B; font-size: 9.8pt; line-height: 1.45; margin: 0; }}
  .cover {{ page-break-after: always; text-align: center; padding-top: 90px; }}
  .cover .tag {{ color: #1E5AA8; font-weight: 700; letter-spacing: 2px; font-size: 11pt; }}
  .cover h1 {{ font-size: 46pt; color: #0F2942; margin: 12px 0 6px; letter-spacing: 2px; }}
  .cover .sub {{ font-size: 15pt; color: #475569; margin-bottom: 42px; }}
  .cover-bar {{ width: 90px; height: 5px; background: linear-gradient(90deg,#1E5AA8,#6A3EB8); margin: 0 auto 30px; border-radius: 3px; }}
  h1.sec {{ color: #0F2942; font-size: 14pt; border-bottom: 2px solid #1E5AA8; padding-bottom: 4px; margin-top: 18px; page-break-after: avoid; }}
  h2 {{ color: #1E5AA8; font-size: 11pt; margin: 12px 0 4px; page-break-after: avoid; }}
  p {{ margin: 5px 0 8px; text-align: justify; }}
  ul {{ margin: 4px 0 10px 18px; padding: 0; }}
  li {{ margin-bottom: 3px; }}
  table {{ width: 100%; border-collapse: collapse; margin: 10px 0 14px; font-size: 8.4pt; page-break-inside: avoid; }}
  th {{ background: #0F2942; color: #fff; text-align: left; padding: 6px 8px; border: 1px solid #0F2942; }}
  td {{ padding: 5px 8px; border: 1px solid #CBD5E1; vertical-align: top; }}
  tr:nth-child(even) td {{ background: #F8FAFC; }}
  .fig {{ text-align: center; margin: 12px 0 16px; page-break-inside: avoid; }}
  .fig img {{ max-width: 100%; border: 1px solid #E2E8F0; border-radius: 6px; }}
  .fig .cap {{ font-size: 8.2pt; font-style: italic; color: #475569; margin-top: 4px; }}
  .pass {{ color: #15803D; font-weight: 700; text-align: center; }}
  code {{ background: #F1F5F9; padding: 1px 4px; border-radius: 3px; font-size: 8pt; font-family: Consolas, monospace; }}
  .kpi-row {{ display: flex; gap: 10px; margin: 12px 0; }}
  .kpi {{ flex: 1; background: #EFF6FF; border-left: 4px solid #1E5AA8; padding: 10px; border-radius: 4px; }}
  .kpi .num {{ font-size: 16pt; font-weight: 800; color: #0F2942; }}
  .kpi .lbl {{ font-size: 8pt; color: #475569; }}
  .pb {{ page-break-before: always; }}
</style>
</head>
<body>

<div class="cover">
  <div class="tag">SOFTWARE REQUIREMENTS SPECIFICATION (SRS)</div>
  <h1>SKILLORA</h1>
  <div class="cover-bar"></div>
  <div class="sub">Salesforce-Based Intelligent Developer Project Management<br>and Team Allocation Platform</div>
  <table style="width:82%; margin: 0 auto; font-size:9.3pt;">
    <tr><th>Document Attribute</th><th>Value</th></tr>
    <tr><td>Version</td><td>2.0 — Final Production &amp; Academic Demonstration Release</td></tr>
    <tr><td>Platform &amp; API</td><td>Salesforce Lightning Platform (API v67.0 / Winter '27)</td></tr>
    <tr><td>Salesforce Org</td><td>Alias: <code>NewOrg</code> | Org ID: <code>00Dhg000000skFdEAI</code></td></tr>
    <tr><td>Primary Admin Email</td><td><code>sshreyans75@gmail.com</code></td></tr>
    <tr><td>Date</td><td>December 2026</td></tr>
    <tr><td>Apex Test Verification</td><td><strong>16 / 16 Passed (100%)</strong> — Run ID: <code>707hg00000DYZSR</code></td></tr>
    <tr><td>Component Code Coverage</td><td><strong>82% – 100%</strong> across all 17 Skillora Apex classes &amp; triggers</td></tr>
  </table>
</div>

<h1 class="sec">1. Introduction</h1>
<p>Skillora is a cloud-native Salesforce platform that connects developers with suitable software projects by automating developer registration, skill profiling, intelligent weighted matching, First-Come First-Served (FCFS) team allocation, availability management, deadline restoration, email notifications, security governance, and executive analytics.</p>

<h1 class="sec">2. Purpose &amp; 3. Scope</h1>
<p>This SRS formally specifies the functional, non-functional, architectural, security, algorithmic, and testing design of Skillora for academic evaluation and live project demonstration. Scope covers all 9 reused custom objects (<code>Project__c</code>, <code>Application__c</code>, <code>Developer__c</code>, <code>Team__c</code>, <code>Team_Member__c</code>, <code>Project_Task__c</code>, <code>Project_Skill__c</code>, <code>Developer_Skill__c</code>, <code>Skill__c</code>) plus <code>Email_Log__c</code> for email auditing.</p>

<h1 class="sec">4. Problem Statement</h1>
<p>Manual project staffing via spreadsheets and ad-hoc emails causes skill mismatches, double-booked developers, race conditions when multiple applicants claim limited team seats, stale availability records after project deadlines pass, and lack of transparent audit trails.</p>

<h1 class="sec">5. Existing System vs. 6. Proposed System</h1>
<p>The pre-enhancement audit identified SOQL/email calls inside loops, fragile label-based lookups (leaving <code>Joined_Date__c</code> null on <code>TM-0003..TM-0013</code>), a +5 bonus granted to unmatched developers, missing ongoing-project conflict checks, missing <code>DeveloperTrigger</code> and Scheduled Apex, invalid hardcoded role values, empty sharing rules, and zero Apex test classes, reports, or dashboards. The enhanced Skillora platform resolves every defect while preserving all existing records and custom objects.</p>

<div class="kpi-row">
  <div class="kpi"><div class="num">9 + 1</div><div class="lbl">Core + Audit Objects</div></div>
  <div class="kpi"><div class="num">16 / 16</div><div class="lbl">Apex Tests Passed (100%)</div></div>
  <div class="kpi"><div class="num">82–100%</div><div class="lbl">Component Coverage</div></div>
  <div class="kpi"><div class="num">7</div><div class="lbl">Email Templates</div></div>
</div>

<h1 class="sec">7. Functional Requirements</h1>
<table>
  <tr><th>ID</th><th>Module</th><th>Requirement</th><th>Implementation</th></tr>
  <tr><td>FR-01</td><td>Developer ID</td><td>Auto-generate unique <code>DEV-XXXX</code> ID preserving existing records.</td><td><code>Developer__c.Developer_ID__c</code></td></tr>
  <tr><td>FR-02</td><td>Registration</td><td>Default Active/Available; send welcome + admin email.</td><td><code>DeveloperTrigger</code> + Handler</td></tr>
  <tr><td>FR-03</td><td>Project Mgmt</td><td>Required skills, team size (1–50), deadline, overdue formula.</td><td><code>Project__c</code> + Rules + Controller</td></tr>
  <tr><td>FR-04</td><td>Skill Matching</td><td>Weighted proficiency, experience, cert, availability, ongoing check.</td><td><code>SkilloraMatchingController</code></td></tr>
  <tr><td>FR-05</td><td>FCFS Allocation</td><td>Sort by timestamp; lock Project &amp; Dev rows; enforce 7 checks.</td><td><code>SkilloraProjectAllocationHandler</code></td></tr>
  <tr><td>FR-06</td><td>Anti-Duplicate</td><td>Block duplicate applications and duplicate team members.</td><td><code>before insert</code> + Handler guards</td></tr>
  <tr><td>FR-07</td><td>Team Creation</td><td>Create/reuse <code>Team__c</code> &amp; <code>Team_Member__c</code> within capacity.</td><td><code>SkilloraApplicationHandler</code></td></tr>
  <tr><td>FR-08</td><td>Availability</td><td>Unavailable on assignment; restore daily after deadline.</td><td><code>AvailabilityService</code> + Scheduler/Batch</td></tr>
  <tr><td>FR-09</td><td>Email System</td><td>7 templates + admin alerts + dedup + <code>Email_Log__c</code> audit.</td><td><code>SkilloraEmailNotification</code></td></tr>
  <tr><td>FR-10</td><td>Security</td><td>OWD, Role Hierarchy, 3 Permission Sets, Sharing Rules, FLS.</td><td>Roles + PermSets + SharingRules</td></tr>
  <tr><td>FR-11</td><td>Analytics</td><td>Real skill demand LWC, 6 reports, 5-chart executive dashboard.</td><td>DashboardController + Analytics</td></tr>
</table>

<h1 class="sec">8. Non-Functional Requirements</h1>
<ul>
  <li><b>Governor-Limit Safety:</b> Fully bulkified SOQL, DML, and email dispatch; zero queries inside loops.</li>
  <li><b>Concurrency Integrity:</b> Sorted <code>FOR UPDATE</code> locking prevents race conditions and deadlocks.</li>
  <li><b>Security:</b> Least-privilege OWDs (Private/Read), Role Hierarchy, Permission Sets, and Sharing Rules.</li>
  <li><b>Auditability &amp; Resilience:</b> Exception-safe <code>Messaging.sendEmail(..., false)</code> logged to <code>Email_Log__c</code>.</li>
  <li><b>Maintainability:</b> Modular trigger/handler architecture, direct API names, 82%–100% test coverage.</li>
</ul>

<h1 class="sec">9. User Roles &amp; 10. Software/Hardware Requirements</h1>
<table>
  <tr><th>Role</th><th>Responsibilities</th><th>Permission Set</th></tr>
  <tr><td>System Administrator</td><td>Full configuration, security, email logs, scheduled Apex monitoring.</td><td><code>Skillora_Admin</code></td></tr>
  <tr><td>Skillora Director</td><td>Executive oversight over all projects, teams, and analytics.</td><td>Inherited via Role Hierarchy</td></tr>
  <tr><td>Skillora Project Manager</td><td>Creates projects/skills, reviews applications, manages teams &amp; tasks.</td><td><code>Skillora_Project_Manager</code></td></tr>
  <tr><td>Skillora Developer</td><td>Maintains skills, browses projects, applies (FCFS), updates tasks.</td><td><code>Skillora_Developer</code></td></tr>
</table>
<p><b>Tech Stack:</b> Salesforce Lightning (API v67.0), Apex, LWC, SOQL, Flow Builder, Salesforce CLI, VS Code, modern Chromium browser, 8 GB RAM recommended.</p>

<h1 class="sec pb">11. System Architecture</h1>
<div class="fig"><img src="{img_uri('architecture.png')}"><div class="cap">Figure 1: Skillora Layered Salesforce System Architecture</div></div>

<h1 class="sec">12. Salesforce Data Model &amp; 13. Object Relationships</h1>
<div class="fig"><img src="{img_uri('erd_data_model.png')}"><div class="cap">Figure 2: Skillora Entity-Relationship Diagram (9 Core Objects + Email_Log__c)</div></div>

<h1 class="sec pb">14. Use Case Diagram</h1>
<div class="fig"><img src="{img_uri('use_case.png')}"><div class="cap">Figure 3: Skillora UML Use Case Diagram</div></div>

<h1 class="sec">15. Activity Diagram</h1>
<div class="fig"><img src="{img_uri('activity_diagram.png')}"><div class="cap">Figure 4: End-to-End Swimlane Activity Diagram</div></div>

<h1 class="sec pb">16. Data Flow Diagram (Level-1)</h1>
<div class="fig"><img src="{img_uri('dfd.png')}"><div class="cap">Figure 5: Skillora Level-1 Data Flow Diagram</div></div>

<h1 class="sec">17. FCFS Allocation Algorithm</h1>
<p>Eligibility is gated by skill matching, profile status, availability, and ongoing project checks; allocation priority among eligible applicants is strictly First-Come, First-Served by <code>Submission_Timestamp__c ASC, CreatedDate ASC, Id ASC</code> under sorted <code>FOR UPDATE</code> locking.</p>
<div class="fig"><img src="{img_uri('fcfs_flow.png')}"><div class="cap">Figure 6: FCFS Allocation &amp; Concurrency Locking Flowchart</div></div>

<h1 class="sec pb">18. Skill Matching Algorithm</h1>
<ul>
  <li><b>Proficiency Ratio:</b> actual ≥ required → 1.0 | diff −1 → 0.75 | diff −2 → 0.50 | else → 0.25.</li>
  <li><b>Experience Penalty:</b> If developer years &lt; <code>Minimum_Experience__c</code>, multiply skill score by 0.75.</li>
  <li><b>Certification Bonus:</b> Certified skill receives +0.05 (capped at 1.0).</li>
  <li><b>Final Score:</b> Weighted average × 100, plus +5 availability bonus <b>only if</b> ≥ 1 skill matches (capped at 100; 0 skills = 0%).</li>
  <li><b>Eligibility Flag:</b> Active + Available + No Other Ongoing Project + ≥ 1 Matched Skill.</li>
</ul>

<h1 class="sec">19. Email Notification Workflow</h1>
<p>7 Classic Email Templates handle Registration, Project Creation, Application Submission, Acceptance, Rejection (with reason), Team Allocation, and Project Completion. Admin alerts route to <code>sshreyans75@gmail.com</code>.</p>
<div class="fig"><img src="{img_uri('email_workflow.png')}"><div class="cap">Figure 7: Automated Email Notification &amp; Audit Workflow</div></div>

<h1 class="sec pb">20. Security Design</h1>
<table>
  <tr><th>Layer</th><th>Implementation</th></tr>
  <tr><td>OWD</td><td><code>Project__c</code>: Public Read Only | <code>Developer__c</code> &amp; <code>Application__c</code>: Private | Child objects: ControlledByParent.</td></tr>
  <tr><td>Role Hierarchy</td><td><code>CEO → Skillora_Director → Skillora_Project_Manager → Skillora_Developer</code></td></tr>
  <tr><td>Permission Sets</td><td><code>Skillora_Admin</code>, <code>Skillora_Project_Manager</code>, <code>Skillora_Developer</code></td></tr>
  <tr><td>Sharing Rules</td><td>Role-based Read on <code>Developer__c</code> &amp; Edit on <code>Application__c</code> for <code>Skillora_Project_Manager</code>.</td></tr>
</table>

<h1 class="sec">21. Testing Strategy &amp; Verified Results</h1>
<p>Executed 16 automated tests (<code>SeeAllData=false</code>, Run ID <code>707hg00000DYZSR</code>): <b>16 Passed, 0 Failed (100% Pass Rate)</b> in 11,272 ms.</p>
<table>
  <tr><th>Test Class</th><th>Method</th><th>Result</th><th>Time</th></tr>
  {test_rows_html}
</table>
<div class="fig"><img src="{img_uri('test_coverage.png')}"><div class="cap">Figure 8: Verified Apex Code Coverage by Component</div></div>

<h1 class="sec pb">21.1 Component Coverage Summary</h1>
<table>
  <tr><th>Apex Class / Trigger</th><th style="text-align:right;">Coverage</th></tr>
  {cov_rows_html}
</table>

<h1 class="sec">22. Limitations</h1>
<ul>
  <li>Salesforce Developer Edition limits outbound external emails per day; all attempts are safely logged in <code>Email_Log__c</code>.</li>
  <li>Org-Wide Coverage (69%) includes unrelated pre-existing practice classes; all Skillora components achieve 82%–100%.</li>
  <li>External developer self-service portal via Experience Cloud is left for future enhancement.</li>
</ul>

<h1 class="sec">23. Future Scope</h1>
<ul>
  <li>Experience Cloud external developer portal with self-registration.</li>
  <li>AI/ML semantic skill matching and predictive sprint duration modeling.</li>
  <li>Slack / Teams webhook integration and GitHub PR-based task completion sync.</li>
  <li>Embedded LWC Skill Match Explorer on Project record pages.</li>
</ul>

<h1 class="sec">24. Conclusion</h1>
<p>Skillora has been successfully audited, repaired, enhanced, secured, deployed, and thoroughly tested on Salesforce. With 100% passing unit tests, 82%–100% component coverage, transaction-safe FCFS allocation, automated team provisioning, scheduled deadline availability restoration, audited email automation, and executive analytics, the platform is complete and ready for live academic demonstration.</p>

</body>
</html>
"""
    html_path = os.path.join(BASE, "Skillora_SRS.html")
    with open(html_path, "w", encoding="utf-8") as f:
        f.write(html)
    return html_path


# ------------------------------------------------------------------
# 4. Build 15-Slide Professional PowerPoint (Skillora_Presentation.pptx)
# ------------------------------------------------------------------
def add_bg(slide, color=PWHITE):
    bg = slide.background
    fill = bg.fill
    fill.solid()
    fill.fore_color.rgb = color


def add_header(slide, category, title):
    bar = slide.shapes.add_shape(MSO_SHAPE.RECTANGLE, PInches(0), PInches(0), PInches(13.333), PInches(0.12))
    bar.fill.solid()
    bar.fill.fore_color.rgb = PBLUE
    bar.line.fill.background()

    tb = slide.shapes.add_textbox(PInches(0.6), PInches(0.28), PInches(10), PInches(0.32))
    p = tb.text_frame.paragraphs[0]
    r = p.add_run()
    r.text = category.upper()
    r.font.size = PPt(10)
    r.font.bold = True
    r.font.color.rgb = PBLUE

    tt = slide.shapes.add_textbox(PInches(0.6), PInches(0.55), PInches(12), PInches(0.6))
    p = tt.text_frame.paragraphs[0]
    r = p.add_run()
    r.text = title
    r.font.size = PPt(26)
    r.font.bold = True
    r.font.color.rgb = PNAVY

    line = slide.shapes.add_shape(MSO_SHAPE.RECTANGLE, PInches(0.6), PInches(1.18), PInches(12.1), PInches(0.03))
    line.fill.solid()
    line.fill.fore_color.rgb = PRGB(0xE2, 0xE8, 0xF0)
    line.line.fill.background()


def add_footer(slide, num):
    ft = slide.shapes.add_textbox(PInches(0.6), PInches(7.05), PInches(10), PInches(0.3))
    p = ft.text_frame.paragraphs[0]
    r = p.add_run()
    r.text = "Skillora — Salesforce Developer Project Management & Team Allocation Platform"
    r.font.size = PPt(9)
    r.font.color.rgb = PGRAY

    pn = slide.shapes.add_textbox(PInches(11.6), PInches(7.05), PInches(1.1), PInches(0.3))
    p = pn.text_frame.paragraphs[0]
    p.alignment = PP_ALIGN.RIGHT
    r = p.add_run()
    r.text = f"{num} / 15"
    r.font.size = PPt(9)
    r.font.bold = True
    r.font.color.rgb = PBLUE


def add_card(slide, x, y, w, h, title, bullets, accent=PBLUE, fc=PLIGHT):
    card = slide.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE, PInches(x), PInches(y), PInches(w), PInches(h))
    card.fill.solid()
    card.fill.fore_color.rgb = fc
    card.line.color.rgb = accent
    card.line.width = PPt(1.2)
    card.adjustments[0] = 0.04

    strip = slide.shapes.add_shape(MSO_SHAPE.RECTANGLE, PInches(x), PInches(y), PInches(w), PInches(0.08))
    strip.fill.solid()
    strip.fill.fore_color.rgb = accent
    strip.line.fill.background()

    tb = slide.shapes.add_textbox(PInches(x + 0.18), PInches(y + 0.18), PInches(w - 0.36), PInches(h - 0.28))
    tf = tb.text_frame
    tf.word_wrap = True
    p0 = tf.paragraphs[0]
    r0 = p0.add_run()
    r0.text = title
    r0.font.size = PPt(13)
    r0.font.bold = True
    r0.font.color.rgb = PNAVY
    p0.space_after = PPt(6)
    for b in bullets:
        p = tf.add_paragraph()
        r = p.add_run()
        r.text = "•  " + b
        r.font.size = PPt(10.5)
        r.font.color.rgb = PDARKTEXT
        p.space_after = PPt(4)


def add_notes(slide, text):
    slide.notes_slide.notes_text_frame.text = text


def build_pptx():
    prs = Presentation()
    prs.slide_width = PInches(13.333)
    prs.slide_height = PInches(7.5)
    blank = prs.slide_layouts[6]

    # Slide 1: Title Slide
    s = prs.slides.add_slide(blank)
    add_bg(s, PNAVY)
    accent = s.shapes.add_shape(MSO_SHAPE.RECTANGLE, PInches(0), PInches(0), PInches(0.28), PInches(7.5))
    accent.fill.solid()
    accent.fill.fore_color.rgb = PBLUE
    accent.line.fill.background()
    pill = s.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE, PInches(0.9), PInches(1.6), PInches(3.6), PInches(0.45))
    pill.fill.solid()
    pill.fill.fore_color.rgb = PBLUE
    pill.line.fill.background()
    pt = pill.text_frame.paragraphs[0]
    pt.alignment = PP_ALIGN.CENTER
    r = pt.add_run()
    r.text = "FINAL ACADEMIC PROJECT PRESENTATION"
    r.font.size = PPt(10)
    r.font.bold = True
    r.font.color.rgb = PWHITE

    tb = s.shapes.add_textbox(PInches(0.9), PInches(2.3), PInches(11.4), PInches(2.5))
    tf = tb.text_frame
    tf.word_wrap = True
    p = tf.paragraphs[0]
    r = p.add_run()
    r.text = "SKILLORA"
    r.font.size = PPt(58)
    r.font.bold = True
    r.font.color.rgb = PWHITE
    p2 = tf.add_paragraph()
    r2 = p2.add_run()
    r2.text = "Salesforce-Based Intelligent Developer Project Management\nand Team Allocation Platform"
    r2.font.size = PPt(23)
    r2.font.color.rgb = PRGB(0xBF, 0xDB, 0xFE)
    p2.space_before = PPt(10)

    mt = s.shapes.add_textbox(PInches(0.9), PInches(5.4), PInches(11.4), PInches(1.2))
    mtf = mt.text_frame
    for line in [
        "Salesforce Lightning Platform (API v67.0)  •  Apex  •  LWC  •  Scheduled Batch  •  Security & Analytics",
        "Primary Contact: sshreyans75@gmail.com   |   Org ID: 00Dhg000000skFdEAI   |   16/16 Tests Passed (100%)",
    ]:
        pl = mtf.add_paragraph()
        rl = pl.add_run()
        rl.text = line
        rl.font.size = PPt(12)
        rl.font.color.rgb = PRGB(0xCB, 0xD5, 0xE1)
        pl.space_after = PPt(4)
    add_notes(s, "Welcome the panel and introduce Skillora — an intelligent Salesforce platform connecting developers and software projects with fair FCFS allocation.")

    # Slide 2: Introduction
    s = prs.slides.add_slide(blank)
    add_bg(s)
    add_header(s, "Overview", "Introduction to Skillora")
    add_card(s, 0.6, 1.55, 5.85, 5.1, "What Is Skillora?", [
        "Cloud-native Salesforce application built on Lightning Experience.",
        "Connects skilled developers with matching software projects automatically.",
        "Manages the complete lifecycle: Registration → Matching → FCFS Allocation → Team Creation → Tasks → Completion.",
        "Built by auditing and upgrading an existing Salesforce org while preserving all 9 custom objects and live data.",
    ], PBLUE)
    add_card(s, 6.85, 1.55, 5.85, 5.1, "Key Highlights (Verified Live Org)", [
        "35 Developers with auto-generated DEV-XXXX IDs.",
        "14 Projects, 14 Skills, 13 Developer Skills, 7 Project Skills.",
        "22 Applications, 11 Teams, 13 Team Members preserved.",
        "16/16 Apex unit tests passing with 82%–100% coverage.",
        "Daily Scheduled Batch job active for deadline-based availability.",
    ], PTEAL)
    add_footer(s, 2)
    add_notes(s, "Highlight that we reused and enhanced the existing org without duplicating objects or losing records.")

    # Slide 3: Problem Statement
    s = prs.slides.add_slide(blank)
    add_bg(s)
    add_header(s, "Motivation", "Problem Statement & Pre-Audit Gaps")
    add_card(s, 0.6, 1.55, 3.85, 4.9, "Manual Allocation Pain", [
        "Spreadsheet/email staffing causes skill mismatches.",
        "Double-booking busy developers across projects.",
        "No audit trail for accepted or rejected applications.",
        "Stale developer availability after deadlines expire.",
    ], PAMBER)
    add_card(s, 4.75, 1.55, 3.85, 4.9, "Existing Code Bugs Found", [
        "SOQL & sendEmail calls inside trigger/controller loops.",
        "Label lookups left Joined_Date__c NULL on team members.",
        "+5 bonus given to unmatched devs (false email alerts).",
        "Invalid role 'Developer' & pattern.cls shadowing bug.",
    ], PRGB(0xDC, 0x26, 0x26))
    add_card(s, 8.9, 1.55, 3.8, 4.9, "Missing Governance", [
        "No DeveloperTrigger or Scheduled Apex job.",
        "No duplicate application blocking on insert.",
        "No Skillora roles, permission sets, or sharing rules.",
        "Zero Apex test classes, reports, or dashboards.",
    ], PPURPLE)
    add_footer(s, 3)

    # Slide 4: Proposed Solution
    s = prs.slides.add_slide(blank)
    add_bg(s)
    add_header(s, "Solution", "Proposed Enhanced Skillora Platform")
    cards = [
        ("Smart Matching", ["Weighted scoring by proficiency, experience & certification.", "0% score for unmatched skills (no false bonus).", "Flags ongoing-project conflicts automatically."], PBLUE),
        ("Safe FCFS Engine", ["Chronological Submission_Timestamp__c queue.", "Sorted FOR UPDATE locks on Project & Developer.", "Prevents capacity overflow & double-booking."], PGREEN),
        ("Full Automation", ["DeveloperTrigger defaults & welcome email.", "Auto Team__c & Team_Member__c creation.", "Daily Batchable + Schedulable availability refresh."], PPURPLE),
        ("Enterprise Ready", ["7 Classic Email Templates + Email_Log__c audit.", "OWDs, Role Hierarchy, 3 PermSets, Sharing Rules.", "6 Reports, 5-chart Dashboard, 16/16 tests pass."], PTEAL),
    ]
    for i, (t, b, c) in enumerate(cards):
        add_card(s, 0.6 + (i % 2) * 6.2, 1.55 + (i // 2) * 2.65, 5.9, 2.35, t, b, c)
    add_footer(s, 4)

    # Slide 5: Project Objectives
    s = prs.slides.add_slide(blank)
    add_bg(s)
    add_header(s, "Goals", "Project Objectives")
    objs = [
        ("01", "Unique Developer Identity", "Auto-generate DEV-0000 IDs and initialize Active/Available profiles."),
        ("02", "Intelligent Skill Matching", "Rank eligible developers by weighted skill fit, experience, and certification."),
        ("03", "Fair & Safe FCFS Allocation", "Enforce arrival priority with deadlock-free FOR UPDATE row locking."),
        ("04", "Automated Team Provisioning", "Create/reuse teams and assign members without exceeding capacity."),
        ("05", "Lifecycle Availability", "Lock developers Unavailable on ongoing work; restore daily after deadlines."),
        ("06", "Audited Email & Security", "7 email templates + admin alerts + RBAC + reports + 82–100% test coverage."),
    ]
    for i, (num, t, d) in enumerate(objs):
        x = 0.6 + (i % 3) * 4.15
        y = 1.6 + (i // 3) * 2.55
        c = s.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE, PInches(x), PInches(y), PInches(3.85), PInches(2.15))
        c.fill.solid()
        c.fill.fore_color.rgb = PLIGHT
        c.line.color.rgb = PBLUE
        c.line.width = PPt(1)
        tb = s.shapes.add_textbox(PInches(x + 0.2), PInches(y + 0.18), PInches(3.45), PInches(1.8))
        tf = tb.text_frame
        tf.word_wrap = True
        p0 = tf.paragraphs[0]
        r0 = p0.add_run()
        r0.text = num
        r0.font.size = PPt(22)
        r0.font.bold = True
        r0.font.color.rgb = PBLUE
        p1 = tf.add_paragraph()
        r1 = p1.add_run()
        r1.text = t
        r1.font.size = PPt(13)
        r1.font.bold = True
        r1.font.color.rgb = PNAVY
        p1.space_after = PPt(4)
        p2 = tf.add_paragraph()
        r2 = p2.add_run()
        r2.text = d
        r2.font.size = PPt(10.5)
        r2.font.color.rgb = PDARKTEXT
    add_footer(s, 5)

    # Slide 6: Technology Stack
    s = prs.slides.add_slide(blank)
    add_bg(s)
    add_header(s, "Technologies", "Technology Stack")
    add_card(s, 0.6, 1.55, 3.85, 5.0, "Salesforce Core", [
        "Lightning Experience (API v67.0)",
        "Custom Objects & Master-Detail / Lookup",
        "Cross-Object Formula Fields",
        "Validation Rules & AutoNumbers",
        "Record-Triggered Flow (Task Auto-Complete)",
    ], PBLUE)
    add_card(s, 4.75, 1.55, 3.85, 5.0, "Programming & UI", [
        "Bulkified Apex Classes & Triggers",
        "Batchable & Schedulable Apex",
        "Lightning Web Components (LWC)",
        "SOQL & AggregateResult Queries",
        "Classic Email Templates & Messaging API",
    ], PPURPLE)
    add_card(s, 8.9, 1.55, 3.8, 5.0, "DevOps & Quality", [
        "Salesforce CLI (sf) & VS Code",
        "Metadata API Source Deployments",
        "Apex Unit Tests (SeeAllData=false)",
        "OWD, Roles, Permission Sets & Sharing",
        "Reports, Dashboards & Email_Log__c",
    ], PTEAL)
    add_footer(s, 6)

    # Slide 7: System Architecture
    s = prs.slides.add_slide(blank)
    add_bg(s)
    add_header(s, "Architecture", "Layered Salesforce System Architecture")
    s.shapes.add_picture(os.path.join(DIAG, "architecture.png"), PInches(0.75), PInches(1.35), width=PInches(11.8))
    add_footer(s, 7)

    # Slide 8: Salesforce Data Model
    s = prs.slides.add_slide(blank)
    add_bg(s)
    add_header(s, "Data Model", "Salesforce Object Model & Relationships (ERD)")
    s.shapes.add_picture(os.path.join(DIAG, "erd_data_model.png"), PInches(1.0), PInches(1.32), width=PInches(11.3))
    add_footer(s, 8)

    # Slide 9: Skill Matching
    s = prs.slides.add_slide(blank)
    add_bg(s)
    add_header(s, "Intelligence", "Weighted Skill-Based Developer Matching")
    add_card(s, 0.6, 1.55, 5.9, 5.0, "Scoring Formula", [
        "Proficiency Ratio: actual ≥ req (1.0), −1 (0.75), −2 (0.50), else (0.25).",
        "Experience Factor: × 0.75 if years < Minimum_Experience__c.",
        "Certification Bonus: +0.05 if Certified__c = true (cap 1.0).",
        "Weighted Base Score = (Σ weight × score / Σ weight) × 100.",
        "+5 Availability Bonus ONLY if ≥ 1 skill matches (capped at 100%).",
        "Developers with 0 matching skills ALWAYS score 0%.",
    ], PBLUE)
    add_card(s, 6.85, 1.55, 5.85, 5.0, "Eligibility & Ranking Controls", [
        "Profile_Status__c must equal 'Active'.",
        "Availability__c must equal 'Available'.",
        "Must NOT have another ongoing project.",
        "Must match ≥ 1 required project skill.",
        "Sorted DESC by Match Score, tie-break by Rating & Experience.",
        "Returns clear ineligibilityReason for transparency.",
    ], PTEAL)
    add_footer(s, 9)

    # Slide 10: FCFS Allocation
    s = prs.slides.add_slide(blank)
    add_bg(s)
    add_header(s, "Allocation Engine", "Transaction-Safe FCFS Allocation Algorithm")
    s.shapes.add_picture(os.path.join(DIAG, "fcfs_flow.png"), PInches(1.15), PInches(1.32), width=PInches(11.0))
    add_footer(s, 10)

    # Slide 11: Email Automation
    s = prs.slides.add_slide(blank)
    add_bg(s)
    add_header(s, "Notifications", "Automated Template-Based Email Workflow")
    s.shapes.add_picture(os.path.join(DIAG, "email_workflow.png"), PInches(0.85), PInches(1.42), width=PInches(11.6))
    add_footer(s, 11)

    # Slide 12: Security
    s = prs.slides.add_slide(blank)
    add_bg(s)
    add_header(s, "Governance", "Salesforce Multi-Layer Security Design")
    add_card(s, 0.6, 1.55, 5.9, 2.35, "Org-Wide Defaults (OWD)", [
        "Project__c: Public Read Only (browse safely).",
        "Developer__c & Application__c: Private.",
        "Child objects: ControlledByParent.",
    ], PBLUE)
    add_card(s, 6.85, 1.55, 5.85, 2.35, "Role Hierarchy", [
        "CEO → Skillora_Director",
        "→ Skillora_Project_Manager",
        "→ Skillora_Developer",
    ], PPURPLE)
    add_card(s, 0.6, 4.15, 5.9, 2.45, "Permission Sets", [
        "Skillora_Admin: Full CRUD + Modify/View All + Email_Log__c.",
        "Skillora_Project_Manager: Projects, Teams, Tasks, App review.",
        "Skillora_Developer: Browse, Skill CRUD, Apply, Update Tasks.",
    ], PGREEN)
    add_card(s, 6.85, 4.15, 5.85, 2.45, "Sharing Rules & FLS", [
        "Developer__c: Read shared to Skillora_Project_Manager.",
        "Application__c: Edit shared to Skillora_Project_Manager.",
        "Explicit FLS on all formula, rejection & log fields.",
    ], PAMBER)
    add_footer(s, 12)

    # Slide 13: Testing Results
    s = prs.slides.add_slide(blank)
    add_bg(s)
    add_header(s, "Quality Assurance", "Verified Apex Test Results & Code Coverage")
    kpis = [
        ("16 / 16", "Tests Passed", PGREEN),
        ("100%", "Pass Rate", PBLUE),
        ("0", "Failures", PTEAL),
        ("82–100%", "Skillora Coverage", PPURPLE),
    ]
    for i, (num, lbl, col) in enumerate(kpis):
        k = s.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE, PInches(0.6 + i * 3.1), PInches(1.4), PInches(2.8), PInches(0.95))
        k.fill.solid()
        k.fill.fore_color.rgb = col
        k.line.fill.background()
        tf = k.text_frame
        p1 = tf.paragraphs[0]
        p1.alignment = PP_ALIGN.CENTER
        r1 = p1.add_run()
        r1.text = num
        r1.font.size = PPt(22)
        r1.font.bold = True
        r1.font.color.rgb = PWHITE
        p2 = tf.add_paragraph()
        p2.alignment = PP_ALIGN.CENTER
        r2 = p2.add_run()
        r2.text = lbl
        r2.font.size = PPt(10)
        r2.font.color.rgb = PRGB(0xE2, 0xE8, 0xF0)
    s.shapes.add_picture(os.path.join(DIAG, "test_coverage.png"), PInches(1.6), PInches(2.5), width=PInches(10.1))
    add_footer(s, 13)

    # Slide 14: Live Project Demonstration
    s = prs.slides.add_slide(blank)
    add_bg(s)
    add_header(s, "Live Demo", "13-Step End-to-End Demonstration Workflow")
    add_card(s, 0.6, 1.55, 5.9, 5.05, "Part A — Setup & Matching (Steps 1–6)", [
        "1. Create a Developer profile (defaults Active / Available).",
        "2. Verify auto-generated DEV-XXXX Developer ID.",
        "3. Add Developer_Skill__c proficiency & years.",
        "4. Create Project__c with required skills, team size & deadline.",
        "5. Inspect ranked Match Scores & eligibility flags.",
        "6. Apply using multiple developers (+ block duplicate).",
    ], PBLUE)
    add_card(s, 6.85, 1.55, 5.85, 5.05, "Part B — Allocation & Analytics (Steps 7–13)", [
        "7. Observe FCFS chronological allocation with row locking.",
        "8. View Accepted & capacity-Rejected apps with reasons.",
        "9. Open auto-created Team__c & Team_Member__c (Joined Date set).",
        "10. Verify accepted devs switched to Unavailable.",
        "11. Complete project / run Batch to restore Available.",
        "12–13. Check Email_Log__c, Reports & Executive Dashboard.",
    ], PGREEN)
    add_footer(s, 14)

    # Slide 15: Conclusion & Future Scope
    s = prs.slides.add_slide(blank)
    add_bg(s, PNAVY)
    bar = s.shapes.add_shape(MSO_SHAPE.RECTANGLE, PInches(0), PInches(0), PInches(13.333), PInches(0.12))
    bar.fill.solid()
    bar.fill.fore_color.rgb = PBLUE
    bar.line.fill.background()

    tt = s.shapes.add_textbox(PInches(0.6), PInches(0.5), PInches(12), PInches(0.7))
    p = tt.text_frame.paragraphs[0]
    r = p.add_run()
    r.text = "Conclusion & Future Scope"
    r.font.size = PPt(30)
    r.font.bold = True
    r.font.color.rgb = PWHITE

    add_card(s, 0.6, 1.55, 5.9, 4.7, "Key Achievements", [
        "Reused all 9 existing custom objects with zero record loss.",
        "Fixed all critical SOQL-in-loop, matching, date & locking bugs.",
        "16/16 passing Apex tests (100%); 82%–100% class coverage.",
        "7 email templates, Email_Log__c audit & scheduled daily job.",
        "Enterprise security, 6 reports & 5-chart executive dashboard.",
    ], PBLUE, PRGB(0x16, 0x3A, 0x5F))

    # Recolor text white inside dark cards on slide 15
    last_shp = s.shapes[len(s.shapes) - 1]
    if last_shp.has_text_frame:
        for p_ in last_shp.text_frame.paragraphs:
            for r_ in p_.runs:
                r_.font.color.rgb = PWHITE

    add_card(s, 6.85, 1.55, 5.85, 4.7, "Future Enhancements", [
        "Experience Cloud external developer self-service portal.",
        "AI/ML semantic skill matching & effort prediction.",
        "Slack / Microsoft Teams real-time allocation alerts.",
        "GitHub PR integration for automatic task progress sync.",
        "Embedded LWC Match Explorer on Project record pages.",
    ], PTEAL, PRGB(0x16, 0x3A, 0x5F))

    last_shp = s.shapes[len(s.shapes) - 1]
    if last_shp.has_text_frame:
        for p_ in last_shp.text_frame.paragraphs:
            for r_ in p_.runs:
                r_.font.color.rgb = PWHITE

    thx = s.shapes.add_textbox(PInches(0.6), PInches(6.5), PInches(12.1), PInches(0.6))
    pt = thx.text_frame.paragraphs[0]
    pt.alignment = PP_ALIGN.CENTER
    rt = pt.add_run()
    rt.text = "Thank You!   •   Questions & Live Demonstration   •   sshreyans75@gmail.com"
    rt.font.size = PPt(14)
    rt.font.bold = True
    rt.font.color.rgb = PRGB(0xBF, 0xDB, 0xFE)

    out = os.path.join(BASE, "Skillora_Presentation.pptx")
    prs.save(out)
    return out


if __name__ == "__main__":
    cov = generate_coverage_chart()
    docx_p = build_srs_docx()
    html_p = build_srs_pdf()
    pptx_p = build_pptx()
    print("Coverage chart:", cov)
    print("DOCX:", docx_p)
    print("HTML:", html_p)
    print("PPTX:", pptx_p)
