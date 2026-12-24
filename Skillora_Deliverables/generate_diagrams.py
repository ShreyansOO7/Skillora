import os
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.patches import FancyBboxPatch, FancyArrowPatch, Ellipse, Rectangle, Polygon

OUT_DIR = r"c:\Users\lenovo\Desktop\salesforce\Skillora_Deliverables\diagrams"
os.makedirs(OUT_DIR, exist_ok=True)

# Consistent professional Skillora palette
NAVY = "#0F2942"
BLUE = "#1E5AA8"
LIGHT_BLUE = "#EBF3FC"
PURPLE = "#6A3EB8"
LIGHT_PURPLE = "#F3ECFA"
TEAL = "#0E7C7B"
LIGHT_TEAL = "#E6F5F5"
AMBER = "#D97706"
LIGHT_AMBER = "#FEF3C7"
RED = "#DC2626"
LIGHT_RED = "#FEE2E2"
GREEN = "#15803D"
LIGHT_GREEN = "#DCFCE7"
GRAY = "#475569"
LIGHT_GRAY = "#F1F5F9"
BORDER = "#CBD5E1"
WHITE = "#FFFFFF"


def box(ax, x, y, w, h, text, fc=LIGHT_BLUE, ec=BLUE, lw=1.6, fs=9, tc=NAVY, bold=False, sub=None, sub_fs=7.3, radius=0.02, alpha=1.0):
    patch = FancyBboxPatch(
        (x, y), w, h,
        boxstyle=f"round,pad=0.008,rounding_size={radius}",
        facecolor=fc, edgecolor=ec, linewidth=lw, alpha=alpha
    )
    ax.add_patch(patch)
    if sub:
        ax.text(x + w / 2, y + h * 0.65, text, ha='center', va='center',
                fontsize=fs, fontweight='bold', color=tc)
        ax.text(x + w / 2, y + h * 0.30, sub, ha='center', va='center',
                fontsize=sub_fs, color=GRAY)
    else:
        ax.text(x + w / 2, y + h / 2, text, ha='center', va='center',
                fontsize=fs, fontweight='bold' if bold else 'normal', color=tc)


def arrow(ax, x1, y1, x2, y2, color=GRAY, lw=1.4, label=None, lx=None, ly=None, style='-|>', rad=0.0, ls='-'):
    arr = FancyArrowPatch(
        (x1, y1), (x2, y2),
        arrowstyle=style, mutation_scale=13,
        color=color, linewidth=lw, linestyle=ls,
        connectionstyle=f"arc3,rad={rad}"
    )
    ax.add_patch(arr)
    if label:
        mx = lx if lx is not None else (x1 + x2) / 2
        my = ly if ly is not None else (y1 + y2) / 2
        ax.text(mx, my, label, ha='center', va='center', fontsize=7,
                color=color, fontweight='bold',
                bbox=dict(boxstyle='round,pad=0.18', fc=WHITE, ec='none', alpha=0.9))


def title_bar(ax, title, subtitle):
    ax.text(0.5, 0.96, title, ha='center', va='center', fontsize=15, fontweight='bold', color=NAVY)
    ax.text(0.5, 0.922, subtitle, ha='center', va='center', fontsize=9, color=GRAY)


def new_fig(w=12, h=7.2):
    fig, ax = plt.subplots(figsize=(w, h), dpi=200)
    fig.patch.set_facecolor(WHITE)
    ax.set_facecolor(WHITE)
    ax.set_xlim(0, 1)
    ax.set_ylim(0, 1)
    ax.axis('off')
    return fig, ax


def draw_architecture():
    fig, ax = new_fig(12.5, 7.6)
    title_bar(ax, "Skillora — Salesforce System Architecture",
              "Layered Cloud-Native Architecture on the Salesforce Platform (API v67.0)")

    # Layer 1: Presentation
    ax.add_patch(FancyBboxPatch((0.03, 0.72), 0.94, 0.16, boxstyle="round,pad=0.008,rounding_size=0.02",
                                fc="#EEF4FF", ec=BLUE, lw=1.4))
    ax.text(0.05, 0.855, "PRESENTATION LAYER  (Salesforce Lightning Experience)", fontsize=8.5, fontweight='bold', color=BLUE)
    items_l1 = [
        ("Skillora Dashboard", "LWC + Real Demand KPIs"),
        ("Project List & Filters", "LWC + All Statuses"),
        ("Lightning Pages & Layouts", "Cross-Object Formulas"),
        ("Reports & Exec Dashboard", "6 Reports + 5 Charts"),
    ]
    for i, (t, s) in enumerate(items_l1):
        box(ax, 0.05 + i * 0.23, 0.745, 0.21, 0.088, t, fc=WHITE, ec=BLUE, fs=8.5, sub=s)

    # Layer 2: Automation & Business Logic
    ax.add_patch(FancyBboxPatch((0.03, 0.41), 0.94, 0.26, boxstyle="round,pad=0.008,rounding_size=0.02",
                                fc="#F5F0FF", ec=PURPLE, lw=1.4))
    ax.text(0.05, 0.645, "APPLICATION & AUTOMATION LAYER  (Bulkified Apex, Triggers & Scheduled Jobs)", fontsize=8.5, fontweight='bold', color=PURPLE)

    row1 = [
        ("DeveloperTrigger", "Defaults & Welcome Email"),
        ("ProjectTrigger", "Open / Complete / Deadline"),
        ("ApplicationTrigger", "Dedup + FCFS + Teams"),
        ("Task Auto-Complete", "Record-Triggered Flow"),
    ]
    for i, (t, s) in enumerate(row1):
        box(ax, 0.05 + i * 0.23, 0.535, 0.21, 0.085, t, fc=WHITE, ec=PURPLE, fs=8.5, sub=s)

    row2 = [
        ("Skill Matching Engine", "Proficiency + Exp + Cert"),
        ("FCFS Allocation Handler", "FOR UPDATE Row Locking"),
        ("Availability Scheduler", "Daily Batchable + Cron"),
        ("Email Notification Svc", "7 Templates + Audit Log"),
    ]
    for i, (t, s) in enumerate(row2):
        box(ax, 0.05 + i * 0.23, 0.432, 0.21, 0.085, t, fc=WHITE, ec=TEAL, fs=8.5, sub=s)

    # Layer 3: Data & Security
    ax.add_patch(FancyBboxPatch((0.03, 0.14), 0.94, 0.22, boxstyle="round,pad=0.008,rounding_size=0.02",
                                fc="#ECFDF5", ec=GREEN, lw=1.4))
    ax.text(0.05, 0.335, "DATA & SECURITY LAYER  (Custom Objects, Formulas, Sharing & FLS)", fontsize=8.5, fontweight='bold', color=GREEN)

    data_boxes = [
        ("Core Skillora Objects", "Project, Developer, Skill,\nDev_Skill, Project_Skill", 0.05, 0.29),
        ("Allocation & Execution", "Application, Team,\nTeam_Member, Project_Task", 0.36, 0.29),
        ("Security & Governance", "OWD (Private/Read), Roles,\n3 PermSets, Sharing Rules", 0.67, 0.28),
    ]
    for t, s, x, w in data_boxes:
        box(ax, x, 0.17, w, 0.13, t, fc=WHITE, ec=GREEN, fs=8.8, sub=s, sub_fs=7.6)

    # External Email Integration
    box(ax, 0.25, 0.035, 0.50, 0.07, "External Email Delivery & Logging  (Salesforce Messaging API  •  Email_Log__c)",
        fc=LIGHT_AMBER, ec=AMBER, fs=8.4, sub="Developer Emails (Developer__c.Email__c)   |   Admin Alerts (sshreyans75@gmail.com)")

    # Vertical connectors
    for x in [0.15, 0.38, 0.62, 0.85]:
        arrow(ax, x, 0.72, x, 0.67, color=NAVY, lw=1.5)
        arrow(ax, x, 0.41, x, 0.36, color=NAVY, lw=1.5)
    arrow(ax, 0.50, 0.14, 0.50, 0.105, color=AMBER, lw=1.6)

    fig.savefig(os.path.join(OUT_DIR, "architecture.png"), bbox_inches='tight', pad_inches=0.15)
    plt.close(fig)


def draw_erd():
    fig, ax = new_fig(13, 8.2)
    title_bar(ax, "Skillora — Salesforce Data Model (ERD)",
              "9 Core Custom Objects + Email_Log__c with Master-Detail (MD) and Lookup Relationships")

    def entity(x, y, w, h, name, fields, color=BLUE, hdr_fc=BLUE):
        ax.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.004,rounding_size=0.012",
                                    fc=WHITE, ec=color, lw=1.5))
        ax.add_patch(FancyBboxPatch((x, y + h - 0.042), w, 0.042,
                                    boxstyle="round,pad=0.004,rounding_size=0.012",
                                    fc=hdr_fc, ec=color, lw=1.2))
        ax.text(x + w / 2, y + h - 0.021, name, ha='center', va='center',
                fontsize=8.2, fontweight='bold', color=WHITE)
        ax.text(x + 0.01, y + h - 0.056, "\n".join(fields), ha='left', va='top',
                fontsize=6.5, color=NAVY, family='monospace', linespacing=1.35)

    # Row 1
    entity(0.03, 0.66, 0.21, 0.22, "Skill__c", [
        "PK Id / Name (Text)",
        "   Category__c (Picklist)",
        "   Status__c (Active*)",
        "   Description__c"
    ], TEAL, TEAL)

    entity(0.37, 0.63, 0.25, 0.25, "Developer__c", [
        "PK Id / Name (Text)",
        "ID Developer_ID__c (DEV-0000)",
        "   Email__c (Email)",
        "   Experience_Level__c",
        "   Years_of_Experience__c",
        "   Rating__c (0-5)",
        "   Profile_Status__c (Active*)",
        "   Availability__c (Available*)"
    ], BLUE, BLUE)

    entity(0.74, 0.62, 0.23, 0.26, "Project__c", [
        "PK Id / Name (Text)",
        "FK Assigned_Developer__c",
        "   Category__c / Priority__c",
        "   Status__c (Draft*/Open/...)",
        "   Team_Size__c (1-50)",
        "   Start_Date__c / Deadline__c",
        "FX Assigned_Developer_ID__c",
        "FX Is_Overdue__c / Days_Rem."
    ], PURPLE, PURPLE)

    # Row 2 (Junctions)
    entity(0.03, 0.37, 0.22, 0.20, "Developer_Skill__c", [
        "ID Name (DS-0000)",
        "MD Developer__c -> Dev",
        "MD Skill__c -> Skill",
        "   Experience_Level__c",
        "   Years_of_Experience__c",
        "   Certified__c (Checkbox)"
    ], TEAL, TEAL)

    entity(0.36, 0.36, 0.26, 0.21, "Application__c", [
        "ID Name (APP-0000)",
        "FK Project__c -> Project",
        "FK Developer__c -> Dev",
        "   Status__c / Match_Score__c",
        "   Submission_Timestamp__c",
        "   Rejection_Reason__c",
        "FX Dev_ID / Email / Deadline"
    ], AMBER, AMBER)

    entity(0.74, 0.37, 0.23, 0.20, "Project_Skill__c", [
        "ID Name (PS-0000)",
        "MD Project__c -> Project",
        "FK Skill__c -> Skill",
        "   Required_Level__c",
        "   Minimum_Experience__c",
        "   Weight__c / Priority__c"
    ], PURPLE, PURPLE)

    # Row 3
    entity(0.03, 0.08, 0.23, 0.20, "Email_Log__c  (Audit)", [
        "ID Name (EL-00000)",
        "   Email_Type__c",
        "   Recipient__c / Subject__c",
        "   Status__c (Sent/Failed/Skip)",
        "   Related_Record_Id__c",
        "   Error_Message__c / Sent_At"
    ], GRAY, GRAY)

    entity(0.34, 0.08, 0.22, 0.20, "Team_Member__c", [
        "ID Name (TM-0000)",
        "FK Team__c -> Team",
        "FK Developer__c -> Dev",
        "   Role__c / Status__c (REQ)",
        "   Joined_Date__c / Score",
        "FX Dev_ID / Project_Name"
    ], GREEN, GREEN)

    entity(0.60, 0.08, 0.18, 0.20, "Team__c", [
        "PK Id / Name (Text)",
        "MD Project__c -> Proj",
        "FK Team_Lead__c -> Dev",
        "   Status__c (Forming/Act)",
        "   Formation_Date__c",
        "   Completion_Date__c"
    ], GREEN, GREEN)

    entity(0.81, 0.08, 0.16, 0.20, "Project_Task__c", [
        "PK Id / Name",
        "MD Project__c -> Proj",
        "FK Assigned_Dev__c",
        "   Status__c / Priority",
        "   Start / Due Date",
        "   Completion__c (%)"
    ], RED, RED)

    # Relationships
    arrow(ax, 0.135, 0.66, 0.135, 0.57, TEAL, label="MD 1:N")
    arrow(ax, 0.37, 0.70, 0.25, 0.49, TEAL, label="MD 1:N", lx=0.30, ly=0.61)
    arrow(ax, 0.74, 0.52, 0.24, 0.72, PURPLE, lw=1.0, ls='--', label="FK Skill", lx=0.64, ly=0.60)
    arrow(ax, 0.85, 0.62, 0.85, 0.57, PURPLE, label="MD 1:N")
    arrow(ax, 0.49, 0.63, 0.49, 0.57, AMBER, label="FK 1:N")
    arrow(ax, 0.74, 0.66, 0.62, 0.49, AMBER, label="FK 1:N", lx=0.69, ly=0.56)
    arrow(ax, 0.62, 0.76, 0.74, 0.76, BLUE, lw=1.2, ls='--', label="Assigned", ly=0.785)
    arrow(ax, 0.60, 0.18, 0.56, 0.18, GREEN, label="1:N", ly=0.205)
    arrow(ax, 0.70, 0.28, 0.78, 0.62, GREEN, lw=1.1, ls='--', label="MD", lx=0.72, ly=0.34)
    arrow(ax, 0.90, 0.28, 0.94, 0.62, RED, lw=1.1, ls='--', label="MD", lx=0.955, ly=0.35)
    arrow(ax, 0.38, 0.63, 0.42, 0.28, GREEN, lw=1.0, ls='--', label="1:N", lx=0.33, ly=0.33)

    # Legend
    ax.text(0.03, 0.02, "Legend:  PK = Primary Key   |   ID = AutoNumber   |   MD = Master-Detail   |   FK = Lookup   |   FX = Cross-Object / Formula Field   |   * = Default Picklist",
            fontsize=7.3, color=GRAY)

    fig.savefig(os.path.join(OUT_DIR, "erd_data_model.png"), bbox_inches='tight', pad_inches=0.15)
    plt.close(fig)


def draw_use_case():
    fig, ax = new_fig(12, 7.2)
    title_bar(ax, "Skillora — UML Use Case Diagram",
              "Interactions Between Actors and Core Platform Capabilities")

    # System boundary
    ax.add_patch(FancyBboxPatch((0.20, 0.07), 0.60, 0.81, boxstyle="round,pad=0.01,rounding_size=0.02",
                                fc="#F8FAFC", ec=NAVY, lw=2.0, ls='--'))
    ax.text(0.50, 0.855, "Skillora Salesforce Platform", ha='center', va='center',
            fontsize=11, fontweight='bold', color=NAVY)

    def actor(x, y, label, color=BLUE):
        ax.add_patch(Ellipse((x, y + 0.055), 0.032, 0.048, fc=WHITE, ec=color, lw=2))
        ax.plot([x, x], [y + 0.03, y - 0.02], color=color, lw=2)
        ax.plot([x - 0.022, x + 0.022], [y + 0.015, y + 0.015], color=color, lw=2)
        ax.plot([x, x - 0.018], [y - 0.02, y - 0.055], color=color, lw=2)
        ax.plot([x, x + 0.018], [y - 0.02, y - 0.055], color=color, lw=2)
        ax.text(x, y - 0.08, label, ha='center', va='center', fontsize=8.5, fontweight='bold', color=NAVY)

    def usecase(x, y, text, fc=LIGHT_BLUE, ec=BLUE, w=0.25, h=0.068):
        ax.add_patch(Ellipse((x, y), w, h, fc=fc, ec=ec, lw=1.4))
        ax.text(x, y, text, ha='center', va='center', fontsize=7.6, color=NAVY, fontweight='bold')

    # Actors
    actor(0.09, 0.68, "Developer", TEAL)
    actor(0.09, 0.30, "Project\nManager", PURPLE)
    actor(0.91, 0.68, "System\nAdministrator", BLUE)
    actor(0.91, 0.30, "Scheduled\nApex Job", AMBER)

    # Use cases (left & right columns)
    left_ucs = [
        (0.36, 0.77, "Register Developer Profile\n(Auto DEV-0000 ID)", LIGHT_TEAL, TEAL),
        (0.36, 0.66, "Manage Skills & Experience", LIGHT_TEAL, TEAL),
        (0.36, 0.55, "View Matched Open Projects", LIGHT_BLUE, BLUE),
        (0.36, 0.44, "Apply to Project (FCFS)", LIGHT_BLUE, BLUE),
        (0.36, 0.33, "Create Project & Req. Skills", LIGHT_PURPLE, PURPLE),
        (0.36, 0.22, "Manage Tasks & Teams", LIGHT_PURPLE, PURPLE),
        (0.36, 0.12, "Mark Project Completed", LIGHT_PURPLE, PURPLE),
    ]
    right_ucs = [
        (0.64, 0.74, "Manage Security, Roles\n& Permission Sets", LIGHT_BLUE, BLUE),
        (0.64, 0.61, "View Reports, Dashboard\n& Email Logs", LIGHT_BLUE, BLUE),
        (0.64, 0.47, "Run Skill Matching Engine", LIGHT_GREEN, GREEN),
        (0.64, 0.34, "Process FCFS Allocation\n& Auto-Create Team", LIGHT_GREEN, GREEN),
        (0.64, 0.20, "Daily Deadline-Based\nAvailability Refresh", LIGHT_AMBER, AMBER),
    ]
    for x, y, t, fc, ec in left_ucs + right_ucs:
        usecase(x, y, t, fc, ec)

    # Links
    for ty in [0.77, 0.66, 0.55, 0.44, 0.22]:
        arrow(ax, 0.115, 0.68, 0.235, ty, TEAL, lw=1.0, style='-')
    for ty in [0.33, 0.22, 0.12, 0.55]:
        arrow(ax, 0.115, 0.30, 0.235, ty, PURPLE, lw=1.0, style='-')
    arrow(ax, 0.115, 0.30, 0.515, 0.47, PURPLE, lw=1.0, style='-', ls='--')
    arrow(ax, 0.885, 0.68, 0.765, 0.74, BLUE, lw=1.0, style='-')
    arrow(ax, 0.885, 0.68, 0.765, 0.61, BLUE, lw=1.0, style='-')
    arrow(ax, 0.885, 0.68, 0.765, 0.34, BLUE, lw=1.0, style='-')
    arrow(ax, 0.885, 0.30, 0.765, 0.20, AMBER, lw=1.1, style='-')
    arrow(ax, 0.485, 0.44, 0.515, 0.34, GREEN, lw=1.1, ls='--', label="<<include>>")
    arrow(ax, 0.485, 0.33, 0.515, 0.47, GREEN, lw=1.1, ls='--', label="<<include>>")

    fig.savefig(os.path.join(OUT_DIR, "use_case.png"), bbox_inches='tight', pad_inches=0.15)
    plt.close(fig)


def draw_activity():
    fig, ax = new_fig(12.5, 7.6)
    title_bar(ax, "Skillora — End-to-End Activity Diagram",
              "Swimlane Workflow from Developer Registration Through Completion & Availability Restoration")

    lanes = [
        (0.03, 0.23, "Developer", LIGHT_TEAL, TEAL),
        (0.26, 0.26, "Project Manager / Admin", LIGHT_PURPLE, PURPLE),
        (0.52, 0.25, "Skillora Apex Engine", LIGHT_BLUE, BLUE),
        (0.77, 0.20, "Email & Scheduler", LIGHT_AMBER, AMBER),
    ]
    for x, w, label, fc, ec in lanes:
        ax.add_patch(Rectangle((x, 0.05), w, 0.83, fc=fc, ec=ec, lw=1.2, alpha=0.45))
        ax.add_patch(Rectangle((x, 0.83), w, 0.05, fc=ec, ec=ec, lw=1.2))
        ax.text(x + w / 2, 0.855, label, ha='center', va='center', fontsize=9, fontweight='bold', color=WHITE)

    # Start dot
    ax.add_patch(Ellipse((0.145, 0.79), 0.022, 0.032, fc=NAVY, ec=NAVY))
    box(ax, 0.055, 0.69, 0.18, 0.065, "Register Profile &\nAdd Skills", fc=WHITE, ec=TEAL, fs=8)
    arrow(ax, 0.145, 0.774, 0.145, 0.755, NAVY)

    box(ax, 0.545, 0.69, 0.20, 0.065, "Assign DEV-0000 ID\n& Default Active/Avail", fc=WHITE, ec=BLUE, fs=7.8)
    arrow(ax, 0.235, 0.722, 0.545, 0.722, NAVY)

    box(ax, 0.79, 0.69, 0.16, 0.065, "Send Welcome &\nAdmin Emails", fc=WHITE, ec=AMBER, fs=7.8)
    arrow(ax, 0.745, 0.722, 0.79, 0.722, NAVY)

    box(ax, 0.285, 0.57, 0.21, 0.07, "Create Project (Open)\nSkills, Size & Deadline", fc=WHITE, ec=PURPLE, fs=7.8)
    box(ax, 0.545, 0.57, 0.20, 0.07, "Score & Rank Eligible\nDevelopers (Match %)", fc=WHITE, ec=BLUE, fs=7.8)
    box(ax, 0.79, 0.57, 0.16, 0.07, "Notify Eligible\nDevs + Admin", fc=WHITE, ec=AMBER, fs=7.8)
    arrow(ax, 0.495, 0.605, 0.545, 0.605, NAVY)
    arrow(ax, 0.745, 0.605, 0.79, 0.605, NAVY)

    box(ax, 0.055, 0.45, 0.18, 0.065, "Submit Project\nApplication", fc=WHITE, ec=TEAL, fs=8)
    arrow(ax, 0.87, 0.57, 0.145, 0.515, AMBER, lw=1.0, ls='--', rad=0.08)

    box(ax, 0.545, 0.44, 0.20, 0.085, "Lock Rows (FOR UPDATE)\nValidate FCFS Rules\nAccept / Reject", fc=LIGHT_GREEN, ec=GREEN, fs=7.6)
    arrow(ax, 0.235, 0.482, 0.545, 0.482, NAVY)

    box(ax, 0.545, 0.30, 0.20, 0.08, "Create/Reuse Team__c\nInsert Team_Member__c\nSet Unavailable", fc=WHITE, ec=BLUE, fs=7.6)
    arrow(ax, 0.645, 0.44, 0.645, 0.38, GREEN, label="Accepted")

    box(ax, 0.79, 0.35, 0.16, 0.08, "Send Accept / Reject\n& Allocation Emails\nLog to Email_Log__c", fc=WHITE, ec=AMBER, fs=7.3)
    arrow(ax, 0.745, 0.46, 0.79, 0.40, RED, label="Rejected", lx=0.77, ly=0.455)
    arrow(ax, 0.745, 0.34, 0.79, 0.37, GREEN)

    box(ax, 0.285, 0.19, 0.21, 0.07, "Complete Tasks (100%)\n& Close Project", fc=WHITE, ec=PURPLE, fs=7.8)
    arrow(ax, 0.545, 0.32, 0.495, 0.24, NAVY)

    box(ax, 0.79, 0.16, 0.16, 0.09, "Daily Scheduled\nBatch Checks\nAll Deadlines", fc=WHITE, ec=AMBER, fs=7.6)
    box(ax, 0.545, 0.10, 0.20, 0.075, "0 Ongoing Projects?\nRestore Available\nElse Keep Unavailable", fc=LIGHT_GREEN, ec=GREEN, fs=7.4)
    arrow(ax, 0.495, 0.22, 0.545, 0.15, NAVY)
    arrow(ax, 0.79, 0.195, 0.745, 0.15, AMBER)

    # End node
    ax.add_patch(Ellipse((0.645, 0.068), 0.028, 0.038, fc=WHITE, ec=NAVY, lw=1.8))
    ax.add_patch(Ellipse((0.645, 0.068), 0.016, 0.022, fc=NAVY, ec=NAVY))
    arrow(ax, 0.645, 0.10, 0.645, 0.087, NAVY)

    fig.savefig(os.path.join(OUT_DIR, "activity_diagram.png"), bbox_inches='tight', pad_inches=0.15)
    plt.close(fig)


def draw_dfd():
    fig, ax = new_fig(12.2, 7.2)
    title_bar(ax, "Skillora — Level-1 Data Flow Diagram (DFD)",
              "Major Processes, External Entities, and Salesforce Data Stores")

    # External Entities (rectangles)
    box(ax, 0.03, 0.72, 0.15, 0.10, "Developer", fc=LIGHT_TEAL, ec=TEAL, bold=True, radius=0.005)
    box(ax, 0.03, 0.22, 0.15, 0.10, "Project Manager", fc=LIGHT_PURPLE, ec=PURPLE, bold=True, radius=0.005)
    box(ax, 0.82, 0.72, 0.15, 0.10, "Admin Email\nsshreyans75@...", fc=LIGHT_AMBER, ec=AMBER, bold=True, fs=7.5, radius=0.005)
    box(ax, 0.82, 0.22, 0.15, 0.10, "Scheduled\nCron Trigger", fc=LIGHT_AMBER, ec=AMBER, bold=True, fs=8, radius=0.005)

    # Processes (rounded circles/pills)
    procs = [
        (0.27, 0.72, 0.19, 0.11, "1.0\nDeveloper\nRegistration", BLUE),
        (0.27, 0.44, 0.19, 0.11, "2.0\nProject &\nSkill Matching", PURPLE),
        (0.27, 0.16, 0.19, 0.11, "3.0\nFCFS Allocation\n& Team Creation", GREEN),
        (0.55, 0.44, 0.19, 0.11, "4.0\nAvailability\nManagement", TEAL),
        (0.55, 0.72, 0.19, 0.11, "5.0\nEmail\nNotifications", AMBER),
    ]
    for x, y, w, h, lbl, c in procs:
        box(ax, x, y, w, h, lbl, fc=WHITE, ec=c, lw=2.0, fs=8.0, bold=True, radius=0.04)

    # Data stores
    stores = [
        (0.54, 0.14, 0.22, 0.06, "D1: Developer__c / Dev_Skill__c"),
        (0.54, 0.05, 0.22, 0.06, "D2: Project__c / Project_Skill__c"),
        (0.25, 0.04, 0.24, 0.06, "D3: Application__c / Team__c / Member"),
        (0.79, 0.46, 0.19, 0.06, "D4: Email_Log__c"),
    ]
    for x, y, w, h, lbl in stores:
        ax.add_patch(Rectangle((x, y), w, h, fc=LIGHT_GRAY, ec=NAVY, lw=1.2))
        ax.plot([x + 0.008, x + w - 0.008], [y, y], color=NAVY, lw=1.6)
        ax.plot([x + 0.008, x + w - 0.008], [y + h, y + h], color=NAVY, lw=1.6)
        ax.text(x + w / 2, y + h / 2, lbl, ha='center', va='center', fontsize=6.6, color=NAVY, fontweight='bold')

    # Flows
    arrow(ax, 0.18, 0.77, 0.27, 0.77, TEAL, label="Profile")
    arrow(ax, 0.46, 0.77, 0.55, 0.77, BLUE, label="Welcome")
    arrow(ax, 0.74, 0.77, 0.82, 0.77, AMBER, label="Alerts")
    arrow(ax, 0.18, 0.27, 0.27, 0.49, PURPLE, label="Project Req.")
    arrow(ax, 0.105, 0.72, 0.27, 0.22, TEAL, label="Apply", lx=0.17, ly=0.52)
    arrow(ax, 0.365, 0.44, 0.365, 0.27, PURPLE, label="Match %")
    arrow(ax, 0.46, 0.495, 0.55, 0.74, PURPLE, label="Open Alert", lx=0.51, ly=0.63)
    arrow(ax, 0.46, 0.215, 0.58, 0.44, GREEN, label="Assigned", lx=0.53, ly=0.33)
    arrow(ax, 0.82, 0.27, 0.74, 0.47, AMBER, label="Daily Run", lx=0.79, ly=0.37)
    arrow(ax, 0.70, 0.72, 0.86, 0.52, AMBER, label="Audit")
    arrow(ax, 0.365, 0.16, 0.365, 0.10, GREEN)
    arrow(ax, 0.645, 0.44, 0.645, 0.20, TEAL)
    arrow(ax, 0.46, 0.18, 0.54, 0.08, PURPLE)

    fig.savefig(os.path.join(OUT_DIR, "dfd.png"), bbox_inches='tight', pad_inches=0.15)
    plt.close(fig)


def draw_fcfs():
    fig, ax = new_fig(12.2, 8.2)
    title_bar(ax, "Skillora — FCFS Allocation & Concurrency Locking Algorithm",
              "Transaction-Safe First-Come, First-Served Evaluation with Deadlock-Free FOR UPDATE Locking")

    steps = [
        (0.50, 0.84, "Application__c Submitted (Before Insert)", "Set Applied_Date, Submission_Timestamp; Block Duplicate (Project + Dev)", LIGHT_BLUE, BLUE),
        (0.50, 0.74, "Sort Queue Strictly by FCFS Order", "ORDER BY Submission_Timestamp__c ASC, CreatedDate ASC, Id ASC", LIGHT_PURPLE, PURPLE),
        (0.50, 0.64, "Acquire Deadlock-Free Row Locks", "SELECT Project__c ... FOR UPDATE   &   SELECT Developer__c ... FOR UPDATE (Sorted IDs)", LIGHT_AMBER, AMBER),
        (0.50, 0.53, "Eligibility & Capacity Validation Checks", "1. Project Open?  2. Dev Active?  3. Dev Available?  4. No Ongoing Project?\n5. Matches Required Skills?  6. Not Duplicate Member?  7. Members < Team_Size?", "#FFFFFF", NAVY),
    ]
    for cx, cy, t, s, fc, ec in steps:
        box(ax, cx - 0.31, cy - 0.036, 0.62, 0.072, t, fc=fc, ec=ec, fs=9.0, sub=s, sub_fs=7.2)

    arrow(ax, 0.50, 0.804, 0.50, 0.776, NAVY)
    arrow(ax, 0.50, 0.704, 0.50, 0.676, NAVY)
    arrow(ax, 0.50, 0.604, 0.50, 0.566, NAVY)

    # Branch: Pass vs Fail
    arrow(ax, 0.32, 0.494, 0.25, 0.41, GREEN, label="ALL PASS", lx=0.26, ly=0.455)
    arrow(ax, 0.68, 0.494, 0.75, 0.41, RED, label="ANY FAIL", lx=0.74, ly=0.455)

    # Left: Accepted path
    box(ax, 0.05, 0.33, 0.40, 0.075, "ACCEPT Application", fc=LIGHT_GREEN, ec=GREEN, fs=9.2,
        sub="Status = 'Accepted' | Save Match_Score__c | Clear Reason")
    box(ax, 0.05, 0.22, 0.40, 0.075, "Update Project & Developer", fc=WHITE, ec=GREEN, fs=8.8,
        sub="Dev Availability = 'Unavailable' | Project = 'Claimed' if Full")
    box(ax, 0.05, 0.11, 0.40, 0.075, "Auto-Create / Reuse Team & Member", fc=WHITE, ec=BLUE, fs=8.8,
        sub="Team__c (Active when Full) + Team_Member__c (Joined_Date, Role)")
    arrow(ax, 0.25, 0.33, 0.25, 0.295, GREEN)
    arrow(ax, 0.25, 0.22, 0.25, 0.185, GREEN)

    # Right: Rejected path
    box(ax, 0.55, 0.33, 0.40, 0.075, "REJECT Application", fc=LIGHT_RED, ec=RED, fs=9.2,
        sub="Status = 'Rejected' | Record Rejection_Reason__c")
    box(ax, 0.55, 0.22, 0.40, 0.075, "Preserve Availability & Capacity", fc=WHITE, ec=RED, fs=8.8,
        sub="No Team Member Created | Remaining Slots Unchanged")
    arrow(ax, 0.75, 0.33, 0.75, 0.295, RED)

    # Merge to email & log
    box(ax, 0.25, 0.015, 0.50, 0.062, "Dispatch Deduplicated Emails & Log to Email_Log__c",
        fc=LIGHT_AMBER, ec=AMBER, fs=8.8, sub="Submitted • Accepted/Rejected • Team Allocation • Admin Copy (sshreyans75@gmail.com)")
    arrow(ax, 0.25, 0.11, 0.38, 0.077, AMBER)
    arrow(ax, 0.75, 0.22, 0.62, 0.077, AMBER)

    fig.savefig(os.path.join(OUT_DIR, "fcfs_flow.png"), bbox_inches='tight', pad_inches=0.15)
    plt.close(fig)


def draw_email_workflow():
    fig, ax = new_fig(12.2, 6.8)
    title_bar(ax, "Skillora — Automated Email Notification Workflow",
              "7 Classic Email Templates • Deduplication Guard • Safe Error Handling • Email_Log__c Audit")

    events = [
        ("1. Developer Registration", "Welcome Email -> Dev Email__c"),
        ("2. Project Opened", "Matched Eligible Devs Only"),
        ("3. Application Submitted", "Confirmation -> Applicant"),
        ("4. Application Accepted", "Acceptance -> Applicant"),
        ("5. Application Rejected", "Rejection + Reason -> Applicant"),
        ("6. Team Member Created", "Team Name, Lead & Role"),
        ("7. Project Completed", "Completion -> All Team Members"),
    ]
    for i, (ev, sub) in enumerate(events):
        y = 0.77 - i * 0.105
        box(ax, 0.04, y, 0.26, 0.078, ev, fc=LIGHT_BLUE, ec=BLUE, fs=8.0, sub=sub, sub_fs=6.8)
        arrow(ax, 0.30, y + 0.039, 0.37, 0.49, BLUE, lw=1.0)

    # Central Engine
    box(ax, 0.37, 0.56, 0.23, 0.14, "Template Engine", fc=LIGHT_PURPLE, ec=PURPLE, fs=9.5,
        sub="Loads Classic EmailTemplate\nApplies {{TOKEN}} Merge\nWith Safe Fallbacks")
    box(ax, 0.37, 0.36, 0.23, 0.14, "Validation & Dedup", fc=LIGHT_TEAL, ec=TEAL, fs=9.5,
        sub="Checks Email Regex & Non-Blank\nStatic Dedup Key Prevents\nDuplicate Trigger Sends")
    box(ax, 0.37, 0.16, 0.23, 0.14, "Messaging.sendEmail", fc=LIGHT_AMBER, ec=AMBER, fs=9.5,
        sub="Single Bulk Call (allOrNone=false)\nGovernor-Limit Safe\ntry/catch Protection")
    arrow(ax, 0.485, 0.56, 0.485, 0.50, NAVY)
    arrow(ax, 0.485, 0.36, 0.485, 0.30, NAVY)

    # Outputs
    box(ax, 0.69, 0.60, 0.26, 0.14, "Developer Inbox", fc=LIGHT_GREEN, ec=GREEN, fs=9.5,
        sub="Actual Email from\nDeveloper__c.Email__c\n(Never Hardcoded)")
    box(ax, 0.69, 0.40, 0.26, 0.14, "Admin Inbox", fc=LIGHT_AMBER, ec=AMBER, fs=9.5,
        sub="sshreyans75@gmail.com\n(Reg, Project Open, Accept,\nProject Complete Summaries)")
    box(ax, 0.69, 0.16, 0.26, 0.16, "Email_Log__c Audit Trail", fc=LIGHT_GRAY, ec=NAVY, fs=9.5,
        sub="Status: Sent / Failed / Skipped\nRecipient, Subject, Type,\nRelated ID, Error & Timestamp")

    arrow(ax, 0.60, 0.25, 0.69, 0.65, GREEN, lw=1.3)
    arrow(ax, 0.60, 0.23, 0.69, 0.46, AMBER, lw=1.3)
    arrow(ax, 0.60, 0.21, 0.69, 0.24, NAVY, lw=1.4)

    fig.savefig(os.path.join(OUT_DIR, "email_workflow.png"), bbox_inches='tight', pad_inches=0.15)
    plt.close(fig)


if __name__ == "__main__":
    draw_architecture()
    draw_erd()
    draw_use_case()
    draw_activity()
    draw_dfd()
    draw_fcfs()
    draw_email_workflow()
    print("Generated 7 diagrams in:", OUT_DIR)
