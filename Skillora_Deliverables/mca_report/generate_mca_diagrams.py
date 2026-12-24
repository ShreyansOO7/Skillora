import os
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
import matplotlib.patches as mpatches
from matplotlib.patches import FancyBboxPatch, FancyArrowPatch, Polygon, Circle, Ellipse

OUT = r"c:\Users\lenovo\Desktop\salesforce\Skillora_Deliverables\mca_report\diagrams"
os.makedirs(OUT, exist_ok=True)

NAVY = "#0B1F3A"
BLUE = "#1D4ED8"
INDIGO = "#4338CA"
PURPLE = "#6D28D9"
TEAL = "#0F766E"
GREEN = "#15803D"
AMBER = "#B45309"
ROSE = "#BE123C"
SLATE = "#475569"
LIGHT = "#F1F5F9"
SOFT_BLUE = "#EFF6FF"
SOFT_INDIGO = "#EEF2FF"
SOFT_GREEN = "#ECFDF5"
SOFT_AMBER = "#FFFBEB"
SOFT_ROSE = "#FFF1F2"
SOFT_TEAL = "#F0FDFA"
BORDER = "#CBD5E1"
WHITE = "#FFFFFF"

plt.rcParams['font.family'] = 'DejaVu Serif'
plt.rcParams['axes.edgecolor'] = BORDER

def new_fig(w=10.5, h=6.0, xlim=(0, 100), ylim=(0, 60)):
    fig, ax = plt.subplots(figsize=(w, h), dpi=220)
    fig.patch.set_facecolor(WHITE)
    ax.set_facecolor(WHITE)
    ax.set_xlim(*xlim)
    ax.set_ylim(*ylim)
    ax.axis('off')
    return fig, ax

def box(ax, x, y, w, h, title, body="", fc=SOFT_BLUE, ec=NAVY, tc=NAVY, bc="#334155", lw=1.3, ts=9.0, bs=7.2, r=1.0, bold=True):
    p = FancyBboxPatch((x, y), w, h, boxstyle=f"round,pad=0.2,rounding_size={r}",
                       facecolor=fc, edgecolor=ec, linewidth=lw, zorder=3)
    ax.add_patch(p)
    if body:
        ax.text(x + w/2, y + h*0.66, title, ha='center', va='center', fontsize=ts,
                fontweight='bold' if bold else 'normal', color=tc, zorder=4)
        ax.text(x + w/2, y + h*0.30, body, ha='center', va='center', fontsize=bs,
                color=bc, zorder=4, linespacing=1.25)
    else:
        ax.text(x + w/2, y + h/2, title, ha='center', va='center', fontsize=ts,
                fontweight='bold' if bold else 'normal', color=tc, zorder=4, linespacing=1.2)

def diamond(ax, cx, cy, w, h, text, fc=SOFT_AMBER, ec=AMBER, fs=7.3):
    pts = [(cx, cy + h/2), (cx + w/2, cy), (cx, cy - h/2), (cx - w/2, cy)]
    poly = Polygon(pts, closed=True, facecolor=fc, edgecolor=ec, linewidth=1.3, zorder=3)
    ax.add_patch(poly)
    ax.text(cx, cy, text, ha='center', va='center', fontsize=fs, fontweight='bold', color=NAVY, zorder=4, linespacing=1.18)

def arrow(ax, x1, y1, x2, y2, label="", color=SLATE, lw=1.2, ls='-', lx=0, ly=0, fs=6.8, rad=0.0):
    arr = FancyArrowPatch((x1, y1), (x2, y2),
                          arrowstyle='-|>,head_length=5,head_width=3',
                          color=color, linewidth=lw, linestyle=ls,
                          connectionstyle=f"arc3,rad={rad}", zorder=2)
    ax.add_patch(arr)
    if label:
        mx, my = (x1 + x2)/2 + lx, (y1 + y2)/2 + ly
        ax.text(mx, my, label, ha='center', va='center', fontsize=fs, color=NAVY,
                bbox=dict(boxstyle='round,pad=0.18', fc=WHITE, ec='none', alpha=0.9), zorder=5)

def header(ax, title, subtitle="", y=57.2, xmax=100):
    ax.text(xmax/2, y, title, ha='center', va='center', fontsize=12.5, fontweight='bold', color=NAVY)
    if subtitle:
        ax.text(xmax/2, y - 2.6, subtitle, ha='center', va='center', fontsize=8.0, color=SLATE)

def save(fig, name):
    path = os.path.join(OUT, name)
    fig.savefig(path, dpi=220, bbox_inches='tight', pad_inches=0.12, facecolor=WHITE)
    plt.close(fig)
    print("Saved", name)

# 1. Architecture Diagram
def make_architecture():
    fig, ax = new_fig(11.4, 7.1, (0, 100), (0, 71))
    header(ax, "Skillora Multi-Layer Salesforce Architecture", "Cloud-native architecture on Salesforce Lightning Platform (API v67/68)", y=68.0)

    layers = [
        (54.2, 9.8, SOFT_BLUE, BLUE, "PRESENTATION LAYER (Lightning Experience & LWC)", [
            (17.6, "skilloraDashboard", "KPIs, Charts, Quick Actions\n(Skillora_Home)"),
            (17.6, "skilloraProjectList", "Projects & 7-Tab Workspace\n(Skillora_Projects)"),
            (17.6, "skilloraTeamList", "Teams & Capacity Rosters\n(Skillora_Teams)"),
            (18.8, "skilloraTeamMemberList", "Full Member Directory\n(Skillora_Team_Members)"),
            (17.6, "skilloraTaskList", "Task CRUD & Progress\n(Skillora_Project_Tasks)")
        ]),
        (41.2, 9.8, SOFT_INDIGO, INDIGO, "CONTROLLER / API LAYER (with sharing @AuraEnabled Apex)", [
            (17.8, "Dashboard & Project", "SkilloraDashboardController\nSkilloraProjectController"),
            (17.8, "Skill Matching", "SkilloraMatchingController\nMatchComparator"),
            (17.8, "Applications", "SkilloraApplicationController\nFCFS Order & Apply"),
            (17.8, "Teams & Members", "SkilloraTeamController\nRoster & Status APIs"),
            (17.8, "Tasks", "SkilloraTaskController\nCRUD + Validation")
        ]),
        (28.2, 9.8, SOFT_TEAL, TEAL, "BUSINESS LOGIC, TRIGGERS & ASYNC AUTOMATION LAYER", [
            (17.8, "5 Apex Triggers", "Developer / DeveloperSkill\nProject / ProjectSkill / App"),
            (17.8, "FCFS & Team Engine", "AllocationHandler (FOR UPDATE)\nApplicationHandler"),
            (17.8, "Availability Engine", "AvailabilityService\nBatch + Daily Scheduler"),
            (17.8, "Email Dispatcher", "ProjectEmailHandler\nEmailNotification + Dedup"),
            (17.8, "Declarative Flow", "Project_Task_Auto_Complete\n11 VRs | 8 Formulas")
        ]),
        (14.8, 10.0, SOFT_GREEN, GREEN, "DATA PERSISTENCE & SECURITY LAYER (10 Custom Objects)", [
            (22, "Core Entities", "Developer__c | Project__c\nSkill__c"),
            (23, "Junction & Matching", "Developer_Skill__c\nProject_Skill__c | Application__c"),
            (22, "Execution & Delivery", "Team__c | Team_Member__c\nProject_Task__c"),
            (21, "Audit & Security", "Email_Log__c | 3 Roles\n3 PermSets | OWDs | 2 Sharing")
        ]),
        (2.0, 9.4, SOFT_AMBER, AMBER, "EXTERNAL MESSAGING, ANALYTICS & SCHEDULING", [
            (29.5, "7 Classic Email Templates", "EMAIL_QUEUE -> SMTP Relay\n(Dev Edition: 15 emails/day)"),
            (28.5, "Analytics Suite", "6 Custom Reports\nSkillora_Executive_Dashboard"),
            (29.5, "Scheduled Cron Job", "Skillora Daily Availability Refresh\n(Daily 00:30 IST / 19:00 UTC)")
        ])
    ]

    for y, h, fc, ec, ltitle, boxes in layers:
        bg = FancyBboxPatch((2.5, y), 95, h, boxstyle="round,pad=0.1,rounding_size=1.0",
                            facecolor=fc, edgecolor=ec, linewidth=1.2, alpha=0.55, zorder=1)
        ax.add_patch(bg)
        ax.text(4.0, y + h - 1.35, ltitle, ha='left', va='center', fontsize=7.6, fontweight='bold', color=ec, zorder=2)
        total_w = sum(b[0] for b in boxes)
        gap = (92 - total_w) / (len(boxes) - 1) if len(boxes) > 1 else 0
        cx = 4.0
        for bw, bt, bb in boxes:
            t_size = 6.4 if len(bt) > 20 else 7.4
            box(ax, cx, y + 0.9, bw, h - 3.15, bt, bb, fc=WHITE, ec=ec, ts=t_size, bs=6.1, r=0.7, lw=1.0)
            cx += bw + gap

    for y1, y2 in [(54.2, 51.0), (41.2, 38.0), (28.2, 24.8), (14.8, 11.4)]:
        for x in [25, 50, 75]:
            arrow(ax, x, y1, x, y2, color=NAVY, lw=1.1)
    save(fig, "fig_4_1_architecture.png")

# 2. DFD Level 0
def make_dfd0():
    fig, ax = new_fig(10.0, 5.4, (0, 100), (0, 54))
    header(ax, "Data Flow Diagram – Level 0 (Context Diagram)", "External entities interacting with the Skillora platform", y=50.5)

    # Central process
    circ = Circle((50, 26), 11.5, facecolor=SOFT_INDIGO, edgecolor=NAVY, linewidth=2.0, zorder=3)
    ax.add_patch(circ)
    ax.text(50, 28.0, "0.0", ha='center', va='center', fontsize=10, fontweight='bold', color=INDIGO, zorder=4)
    ax.text(50, 24.5, "SKILLORA\nPlatform\n(Salesforce CRM)", ha='center', va='center', fontsize=10, fontweight='bold', color=NAVY, zorder=4)

    box(ax, 4, 33, 21, 9, "Director / Admin", "Full Governance &\nAudit Access", fc=SOFT_BLUE, ec=BLUE, ts=9, bs=7)
    box(ax, 4, 10, 21, 9, "Project Manager", "Projects, Skills,\nTasks & Teams", fc=SOFT_TEAL, ec=TEAL, ts=9, bs=7)
    box(ax, 75, 33, 21, 9, "Developer", "Profile, Skills &\nApplications", fc=SOFT_GREEN, ec=GREEN, ts=9, bs=7)
    box(ax, 75, 10, 21, 9, "Email / Cron\nSubsystems", "SMTP Relay &\nDaily Scheduler", fc=SOFT_AMBER, ec=AMBER, ts=8.5, bs=7)

    arrow(ax, 25, 39, 40.5, 32, "Config, Approvals,\nAudit Queries", BLUE, ly=2.3, lx=-1.5)
    arrow(ax, 40.0, 29.8, 25, 35.5, "Reports, Dashboards,\nAdmin Alerts", BLUE, ly=-2.3, lx=0)

    arrow(ax, 25, 16, 40.5, 21.5, "Projects, Skills,\nTasks, Decisions", TEAL, ly=2.3, lx=-1.5)
    arrow(ax, 40.0, 19.2, 25, 13.0, "Match Scores, Team\n& Task Status", TEAL, ly=-2.3)

    arrow(ax, 75, 39, 59.5, 32, "Profile, Skills,\nApplications", GREEN, ly=2.3, lx=1.5)
    arrow(ax, 60.0, 29.8, 75, 35.5, "DEV-ID, Allocations,\nProject Alerts", GREEN, ly=-2.3)

    arrow(ax, 60.0, 19.5, 75, 13.0, "EMAIL_QUEUE\nPayloads", AMBER, ly=-2.3)
    arrow(ax, 75, 16.0, 59.5, 21.8, "Send Results,\nDaily Trigger", AMBER, ly=2.3, lx=1.5)

    save(fig, "fig_4_2_dfd_level0.png")

# 3. DFD Level 1
def make_dfd1():
    fig, ax = new_fig(11, 6.4, (0, 100), (0, 64))
    header(ax, "Data Flow Diagram – Level 1 (Core Skillora Processes)", "Decomposition into six functional processes and Salesforce data stores", y=61.0)

    procs = [
        (6, 39, "1.0\nDeveloper &\nSkill Mgmt"),
        (30, 39, "2.0\nProject &\nSkill Mgmt"),
        (54, 39, "3.0\nSkill Matching\nEngine"),
        (78, 39, "4.0\nFCFS Allocation\n& Team Creation"),
        (22, 16, "5.0\nAvailability &\nTask Mgmt"),
        (62, 16, "6.0\nNotification &\nAudit Logging")
    ]
    for x, y, lbl in procs:
        box(ax, x, y, 16, 12, lbl, "", fc=SOFT_INDIGO, ec=INDIGO, ts=8.2, r=1.8)

    # Data stores
    stores = [
        (6, 4, "D1: Developer__c /\nDeveloper_Skill__c"),
        (30, 4, "D2: Project__c /\nProject_Skill__c"),
        (54, 4, "D3: Application__c /\nTeam__c / Member"),
        (78, 4, "D4: Project_Task__c /\nEmail_Log__c")
    ]
    for x, y, lbl in stores:
        p = FancyBboxPatch((x, y), 18, 6.2, boxstyle="square,pad=0.1", facecolor=SOFT_GREEN, edgecolor=GREEN, lw=1.2, zorder=3)
        ax.add_patch(p)
        ax.text(x + 9, y + 3.1, lbl, ha='center', va='center', fontsize=6.6, fontweight='bold', color=NAVY, zorder=4)

    arrow(ax, 22, 45, 30, 45, "", SLATE)
    arrow(ax, 46, 45, 54, 45, "Skills", BLUE, ly=2.0)
    arrow(ax, 70, 45, 78, 45, "Scores", BLUE, ly=2.0)
    arrow(ax, 14, 39, 14, 10.4, "DEV-XXXX", GREEN, lx=-4.8, fs=6.2)
    arrow(ax, 38, 39, 38, 10.4, "Project Data", GREEN, lx=-4.8, fs=6.2)
    arrow(ax, 86, 39, 64, 10.4, "Accept/Team", GREEN, lx=2.8, ly=1.2, fs=6.2)
    arrow(ax, 82, 39, 38, 22.0, "Mark\nUnavailable", AMBER, lx=0, ly=2.2, fs=6.2)
    arrow(ax, 62, 39, 70, 28.0, "Eligible\nList", PURPLE, lx=2.6, fs=6.2)
    arrow(ax, 70, 16, 86, 10.4, "Email_Log__c", ROSE, lx=3.5, fs=6.2)
    arrow(ax, 30, 16, 82, 10.4, "Task Status", TEAL, ly=2.1, fs=6.2)
    arrow(ax, 18, 39, 62, 24.0, "Welcome /\nLate Skill", PURPLE, ly=2.6, fs=6.0, rad=0.05)

    save(fig, "fig_4_3_dfd_level1.png")

# 4. DFD Level 2
def make_dfd2():
    fig, ax = new_fig(11, 5.8, (0, 100), (0, 58))
    header(ax, "Data Flow Diagram – Level 2 (FCFS Allocation & Notification Pipeline)", "Detailed sub-processes triggered on Application__c insert and skill changes", y=55.0)

    steps = [
        (3, 33, "4.1\nStamp Time &\nDedup Check", "Submission_Timestamp__c\nUnique Dev+Project"),
        (27, 33, "4.2\nSort FCFS &\nLock Project", "ORDER BY Timestamp, Id\nSELECT ... FOR UPDATE"),
        (51, 33, "4.3\nEligibility &\nCapacity Gate", "Active + Available\nNo Ongoing | Cap Check"),
        (75, 33, "4.4\nAccept / Reject\nDecision", "Status__c + Rejection\nReason__c"),
        (15, 11, "4.5\nCreate / Reuse\nTeam & Member", "Team__c + Team_Member__c\nRole + Match Score"),
        (43, 11, "4.6\nUpdate Dev\nAvailability", "Set Unavailable\n(Active ongoing check)"),
        (71, 11, "6.1\nDedup & Send\nEmail + Log", "Check Email_Log__c\nSendBulk + Insert Logs")
    ]
    for x, y, t, b in steps:
        box(ax, x, y, 20, 13.5, t, b, fc=SOFT_BLUE, ec=INDIGO, ts=8.0, bs=6.5, r=1.0)

    arrow(ax, 23, 39.7, 27, 39.7, "", NAVY)
    arrow(ax, 47, 39.7, 51, 39.7, "", NAVY)
    arrow(ax, 71, 39.7, 75, 39.7, "", NAVY)
    arrow(ax, 82, 33, 25, 24.5, "Accepted", GREEN, ly=2.0, fs=6.5)
    arrow(ax, 35, 17.7, 43, 17.7, "", TEAL)
    arrow(ax, 63, 17.7, 71, 17.7, "", PURPLE)
    arrow(ax, 88, 33, 83, 24.5, "Rejected\nNotice", ROSE, lx=3.5, fs=6.4)
    save(fig, "fig_4_4_dfd_level2.png")

# 5. ERD / Salesforce Data Model (10 Custom Objects)
def make_erd():
    fig, ax = new_fig(11.4, 7.0, (0, 114), (0, 70))
    header(ax, "Skillora Entity Relationship Diagram (10 Custom Objects)", "Master-Detail (solid bold) and Lookup (dashed) relationships verified from metadata", y=67.0, xmax=114)

    objs = [
        (4, 43, 21, 16, "Developer__c", "Developer_ID__c (DEV-XXXX)\nEmail__c | Rating__c\nYears_of_Experience__c\nProfile_Status__c\nAvailability__c", SOFT_GREEN, GREEN),
        (31, 46, 20, 13, "Developer_Skill__c", "Developer__c (MD)\nSkill__c (Lookup)\nExperience_Level__c\nYears_of_Experience__c\nCertified__c", SOFT_TEAL, TEAL),
        (57, 47, 17, 11, "Skill__c", "Name\nCategory__c\nStatus__c", SOFT_AMBER, AMBER),
        (80, 46, 20, 13, "Project_Skill__c", "Project__c (MD)\nSkill__c (Lookup)\nRequired_Level__c\nMinimum_Experience__c\nWeight__c | Priority__c", SOFT_TEAL, TEAL),
        (84, 18, 25, 18, "Project__c", "Name | Description__c\nCategory__c | Team_Size__c\nStart_Date__c | Deadline__c\nStatus__c | Priority__c\nAssigned_Developer__c (LU)\nDays_Remaining__c (Formula)\nIs_Overdue__c (Formula)", SOFT_BLUE, BLUE),
        (43, 21, 24, 17, "Application__c", "Project__c (Lookup)\nDeveloper__c (Lookup)\nSubmission_Timestamp__c\nMatch_Score__c | Status__c\nRejection_Reason__c\nDeveloper_ID__c (Formula)\nDeveloper_Email__c (Formula)", SOFT_INDIGO, INDIGO),
        (52, 2, 23, 13, "Team__c", "Project__c (MD)\nTeam_Lead__c (Lookup)\nStatus__c | Formation_Date__c\nCompletion_Date__c\nTeam_Description__c", SOFT_BLUE, BLUE),
        (20, 2, 24, 14, "Team_Member__c", "Team__c (MD)\nDeveloper__c (Lookup)\nRole__c | Status__c\nMatch_Score__c | Joined_Date__c\nDeveloper_ID__c (Formula)\nProject_Name__c (Formula)", SOFT_INDIGO, INDIGO),
        (84, 1, 24, 12, "Project_Task__c", "Project__c (MD)\nAssigned_Developer__c (LU)\nPriority__c | Status__c\nStart_Date__c | Due_Date__c\nCompletion__c (%)", SOFT_TEAL, TEAL),
        (3, 21, 22, 13, "Email_Log__c", "Recipient__c | Subject__c\nEmail_Type__c | Status__c\nRelated_Record_Id__c\nSent_At__c | Error_Message__c", SOFT_ROSE, ROSE)
    ]
    for x, y, w, h, t, b, fc, ec in objs:
        box(ax, x, y, w, h, t, b, fc=fc, ec=ec, ts=7.9, bs=5.8, r=0.8, lw=1.3)

    # Relationships
    arrow(ax, 25, 52, 31, 52, "1:N MD", GREEN, lw=1.7, ly=2.2, fs=6.0)
    arrow(ax, 57, 52.5, 51, 52.5, "1:N LU", AMBER, ls='--', ly=2.2, fs=6.0)
    arrow(ax, 74, 52.5, 80, 52.5, "1:N LU", AMBER, ls='--', ly=2.2, fs=6.0)
    arrow(ax, 95, 36, 95, 46, "1:N MD", BLUE, lw=1.7, lx=4.5, fs=6.0)
    arrow(ax, 25, 45, 43, 33, "1:N LU", INDIGO, ls='--', ly=2.2, fs=6.0)
    arrow(ax, 84, 29, 67, 29, "1:N LU", INDIGO, ls='--', ly=2.2, fs=6.0)
    arrow(ax, 84, 20, 75, 11, "1:N MD", BLUE, lw=1.7, lx=3.8, fs=6.0)
    arrow(ax, 52, 8.5, 44, 8.5, "1:N MD", BLUE, lw=1.7, ly=2.1, fs=6.0)
    arrow(ax, 25, 44, 34, 16, "1:N LU", INDIGO, ls='--', lx=-1.8, ly=0.0, fs=6.0, rad=-0.12)
    arrow(ax, 96, 18, 96, 13, "1:N MD", TEAL, lw=1.7, lx=4.6, fs=6.0)

    # Legend
    ax.plot([4, 10], [17.5, 17.5], color=BLUE, lw=2.0)
    ax.text(11, 17.5, "Master-Detail (MD)", va='center', fontsize=6.5, color=NAVY)
    ax.plot([4, 10], [15.5, 15.5], color=AMBER, lw=1.5, ls='--')
    ax.text(11, 15.5, "Lookup (LU)", va='center', fontsize=6.5, color=NAVY)

    save(fig, "fig_4_5_erd.png")

# 6. Use Case Diagram
def make_use_case():
    fig, ax = new_fig(10.6, 6.2, (0, 106), (0, 62))
    header(ax, "Skillora Use Case Diagram", "Actors and core system interactions across Skillora modules", y=59.2, xmax=106)

    sys_box = FancyBboxPatch((24, 4), 58, 50, boxstyle="round,pad=0.2,rounding_size=1.2",
                             facecolor="#F8FAFC", edgecolor=NAVY, lw=1.6, zorder=1)
    ax.add_patch(sys_box)
    ax.text(53, 52.0, "SKILLORA PLATFORM", ha='center', va='center', fontsize=9.5, fontweight='bold', color=NAVY)

    cases = [
        (53, 46.5, "Register Developer & Auto ID"),
        (53, 41.0, "Manage Developer Skills"),
        (53, 35.5, "Create Project & Required Skills"),
        (53, 30.0, "Run Skill Matching & View Scores"),
        (53, 24.5, "Apply & Process FCFS Allocation"),
        (53, 19.0, "Manage Team & Team Members"),
        (53, 13.5, "Manage Project Tasks (CRUD)"),
        (53, 8.0,  "View Reports, Dashboard & Email Logs")
    ]
    for cx, cy, lbl in cases:
        e = Ellipse((cx, cy), 38, 4.3, facecolor=SOFT_BLUE, edgecolor=BLUE, lw=1.1, zorder=3)
        ax.add_patch(e)
        ax.text(cx, cy, lbl, ha='center', va='center', fontsize=7.2, fontweight='bold', color=NAVY, zorder=4)

    def actor(ax, x, y, name, c=NAVY):
        ax.add_patch(Circle((x, y + 3.2), 1.4, fc=WHITE, ec=c, lw=1.4, zorder=4))
        ax.plot([x, x], [y + 1.8, y - 1.5], color=c, lw=1.4)
        ax.plot([x - 2.0, x + 2.0], [y + 0.5, y + 0.5], color=c, lw=1.4)
        ax.plot([x, x - 1.6], [y - 1.5, y - 3.6], color=c, lw=1.4)
        ax.plot([x, x + 1.6], [y - 1.5, y - 3.6], color=c, lw=1.4)
        ax.text(x, y - 5.4, name, ha='center', va='center', fontsize=7.5, fontweight='bold', color=c)

    actor(ax, 10, 42, "Director /\nAdmin", BLUE)
    actor(ax, 10, 19, "Project\nManager", TEAL)
    actor(ax, 96, 40, "Developer", GREEN)
    actor(ax, 96, 17, "Apex Scheduler\n/ Triggers", AMBER)

    for cy in [46.5, 35.5, 19.0, 8.0]:
        ax.plot([13, 34], [42, cy], color=BLUE, lw=0.9, alpha=0.8)
    for cy in [35.5, 30.0, 19.0, 13.5, 8.0]:
        ax.plot([13, 34], [19, cy], color=TEAL, lw=0.9, alpha=0.8)
    for cy in [46.5, 41.0, 30.0, 24.5, 13.5]:
        ax.plot([93, 72], [40, cy], color=GREEN, lw=0.9, alpha=0.8)
    for cy in [24.5, 19.0, 8.0]:
        ax.plot([93, 72], [17, cy], color=AMBER, lw=0.9, alpha=0.8, ls='--')

    save(fig, "fig_4_6_use_case.png")

# 7. Activity Diagram
def make_activity():
    fig, ax = new_fig(10.5, 6.2, (0, 105), (0, 62))
    header(ax, "End-to-End Skillora Activity Diagram", "Swimlane flow across Developer, Project Manager, and Salesforce Automation", y=59.2, xmax=105)

    lanes = [
        (3, 32, "DEVELOPER", SOFT_GREEN, GREEN),
        (36, 33, "PROJECT MANAGER / ADMIN", SOFT_BLUE, BLUE),
        (70, 32, "SALESFORCE AUTOMATION", SOFT_INDIGO, INDIGO)
    ]
    for lx, lw, title, fc, ec in lanes:
        ax.add_patch(FancyBboxPatch((lx, 3), lw, 51, boxstyle="round,pad=0.1,rounding_size=0.8",
                                    facecolor=fc, edgecolor=ec, lw=1.1, alpha=0.35, zorder=1))
        ax.text(lx + lw/2, 51.8, title, ha='center', va='center', fontsize=8.0, fontweight='bold', color=ec)

    ax.add_patch(Circle((19, 47.5), 1.2, fc=NAVY, ec=NAVY, zorder=4))
    box(ax, 7, 39.5, 24, 5.2, "Create Profile & Add Skills", "", fc=WHITE, ec=GREEN, ts=7.3)
    box(ax, 40, 39.5, 25, 5.2, "Create Project & Req. Skills", "", fc=WHITE, ec=BLUE, ts=7.3)
    box(ax, 74, 39.5, 24, 5.2, "Generate DEV-ID, Match\n& Email Eligible Devs", "", fc=WHITE, ec=INDIGO, ts=6.9)
    box(ax, 7, 29.0, 24, 5.2, "Submit Application", "", fc=WHITE, ec=GREEN, ts=7.3)
    box(ax, 74, 29.0, 24, 5.2, "Sort FCFS, Lock Project\nCheck Eligibility & Cap", "", fc=WHITE, ec=INDIGO, ts=6.9)
    diamond(ax, 86, 20.5, 16, 7.0, "Eligible &\nCap OK?", fc=SOFT_AMBER, ec=AMBER, fs=6.9)
    box(ax, 74, 7.0, 24, 6.2, "Accept → Team & Member\nDev Unavailable + Email", "", fc=SOFT_GREEN, ec=GREEN, ts=6.7)
    box(ax, 40, 17.5, 25, 6.0, "Assign Tasks, Monitor\nProgress & Complete", "", fc=WHITE, ec=BLUE, ts=6.9)
    box(ax, 40, 7.0, 25, 6.0, "Reject + Reason Email\n(Or Daily Availability Job)", "", fc=SOFT_ROSE, ec=ROSE, ts=6.7)
    ax.add_patch(Circle((52.5, 4.3), 1.0, fc=WHITE, ec=NAVY, lw=1.4, zorder=4))
    ax.add_patch(Circle((52.5, 4.3), 0.55, fc=NAVY, ec=NAVY, zorder=5))

    arrow(ax, 19, 46.3, 19, 44.7, color=NAVY)
    arrow(ax, 31, 42.1, 40, 42.1, color=NAVY)
    arrow(ax, 65, 42.1, 74, 42.1, color=NAVY)
    arrow(ax, 74, 39.5, 27, 34.2, "Project Alert", PURPLE, ly=2.0, fs=6.2)
    arrow(ax, 31, 31.6, 74, 31.6, color=NAVY)
    arrow(ax, 86, 29.0, 86, 24.0, color=NAVY)
    arrow(ax, 86, 17.0, 86, 13.2, "Yes", GREEN, lx=2.6, fs=6.5)
    arrow(ax, 78, 20.5, 65, 10.5, "No", ROSE, lx=-2.2, ly=1.8, fs=6.5)
    arrow(ax, 74, 10.1, 65, 19.5, color=BLUE)
    arrow(ax, 52.5, 17.5, 52.5, 13.0, color=BLUE)
    save(fig, "fig_4_7_activity.png")

# 8. Sequence Diagram
def make_sequence():
    fig, ax = new_fig(11.2, 6.4, (0, 112), (0, 64))
    header(ax, "Sequence Diagram: Project Open, Late Skill Trigger, FCFS & Team Allocation", "Exact runtime call chain verified in NewOrg", y=61.2, xmax=112)

    parts = [
        (10, "User / UI"),
        (29, "Project / Skill\nTriggers"),
        (49, "EmailHandler &\nEmailNotif"),
        (69, "Matching\nController"),
        (88, "FCFS Alloc &\nAppHandler"),
        (104, "Email_Log__c /\nEMAIL_QUEUE")
    ]
    for x, lbl in parts:
        box(ax, x - 7.5, 51, 15, 5.8, lbl, "", fc=SOFT_BLUE, ec=NAVY, ts=6.8, r=0.6)
        ax.plot([x, x], [51, 4], color=SLATE, lw=1.0, ls='--', zorder=1)

    msgs = [
        (46.5, 10, 29, "1. Insert Project (Open)", NAVY),
        (43.0, 29, 49, "2. sendProjectNotifications()", INDIGO),
        (39.5, 49, 69, "3. getMatchesByProject() -> []", BLUE),
        (36.0, 49, 104, "4. Admin Open Email + Log", AMBER),
        (31.5, 10, 29, "5. Insert Dev_Skill / Proj_Skill", GREEN),
        (28.0, 29, 49, "6. Re-invoke (Dedup Check)", INDIGO),
        (24.5, 49, 69, "7. Score Eligible Devs (100%)", BLUE),
        (21.0, 49, 104, "8. Dev Notification (No Dup Admin)", GREEN),
        (16.5, 10, 88, "9. Submit Application (FCFS)", TEAL),
        (13.0, 88, 88, "", NAVY),
        (11.5, 88, 69, "10. FOR UPDATE + Eligibility", BLUE),
        (8.0, 88, 104, "11. Accept + Team + Member + Email", GREEN)
    ]
    for y, x1, x2, lbl, col in msgs:
        if x1 == x2:
            continue
        arrow(ax, x1, y, x2, y, lbl, col, lw=1.3, ly=1.5, fs=6.4)

    save(fig, "fig_4_8_sequence.png")

# 9. Skill Matching Flowchart
def make_skill_matching():
    fig, ax = new_fig(10.0, 6.2, (0, 100), (0, 62))
    header(ax, "Skill Matching Algorithm Flowchart", "Implemented in SkilloraMatchingController.getMatchesByProject()", y=59.0)

    box(ax, 30, 50, 40, 5.2, "Load Project_Skill__c & Active Developer__c", fc=SOFT_BLUE, ec=BLUE, ts=7.6)
    box(ax, 30, 42, 40, 5.2, "Query Ongoing Projects & Developer_Skill__c", fc=SOFT_BLUE, ec=BLUE, ts=7.6)
    box(ax, 30, 34, 40, 5.2, "Compute Level Ratio (1.0 / 0.75 / 0.50 / 0.25)\n× Exp Penalty (0.75 if below min) + Cert (+0.05)", fc=SOFT_INDIGO, ec=INDIGO, ts=7.0)
    diamond(ax, 50, 25.0, 26, 7.6, "matchedSkills > 0?", fc=SOFT_AMBER, ec=AMBER, fs=7.3)
    box(ax, 6, 21.5, 22, 6.8, "matchScore = 0\nisEligible = false\n(No +5 Bonus)", fc=SOFT_ROSE, ec=ROSE, ts=7.0)
    box(ax, 71, 21.5, 25, 6.8, "Weighted % + 5 if Avail\nCap at 100.00", fc=SOFT_GREEN, ec=GREEN, ts=7.0)
    box(ax, 27, 11.5, 46, 6.2, "Eligibility Check: Active ∧ Available\n∧ No Other Ongoing Project ∧ matchedSkills > 0", fc=SOFT_TEAL, ec=TEAL, ts=7.1)
    box(ax, 27, 3.0, 46, 5.2, "Sort Descending (Score → Rating → Experience)", fc=SOFT_INDIGO, ec=NAVY, ts=7.4)

    arrow(ax, 50, 50, 50, 47.2, color=NAVY)
    arrow(ax, 50, 42, 50, 39.2, color=NAVY)
    arrow(ax, 50, 34, 50, 28.8, color=NAVY)
    arrow(ax, 37, 25.0, 28, 25.0, "No", ROSE, ly=2.0)
    arrow(ax, 63, 25.0, 71, 25.0, "Yes", GREEN, ly=2.0)
    arrow(ax, 83.5, 21.5, 73, 14.6, color=GREEN)
    arrow(ax, 17, 21.5, 27, 14.6, color=ROSE)
    arrow(ax, 50, 11.5, 50, 8.2, color=NAVY)
    save(fig, "fig_4_9_skill_matching.png")

# 10. FCFS Flowchart
def make_fcfs():
    fig, ax = new_fig(10.0, 6.4, (0, 100), (0, 64))
    header(ax, "FCFS Allocation & Record-Locking Flowchart", "Implemented in SkilloraProjectAllocationHandler (Transaction-Safe)", y=61.0)

    box(ax, 29, 52, 42, 5.0, "ApplicationTrigger (Before/After Insert)\nStamp Submission_Timestamp__c & Dedup", fc=SOFT_BLUE, ec=BLUE, ts=7.3)
    box(ax, 29, 44, 42, 5.0, "Sort Project IDs & Lock Projects\nSELECT ... FROM Project__c FOR UPDATE", fc=SOFT_INDIGO, ec=INDIGO, ts=7.2)
    box(ax, 29, 36, 42, 5.0, "Order Pending Applications Strictly FCFS\n(Timestamp ASC, CreatedDate ASC, Id ASC)", fc=SOFT_INDIGO, ec=INDIGO, ts=7.2)
    diamond(ax, 50, 26.5, 28, 8.2, "Active + Available +\nNo Ongoing + Skill Match\n+ Cap Remaining?", fc=SOFT_AMBER, ec=AMBER, fs=6.4)
    box(ax, 4, 22.8, 25, 7.2, "Status = Rejected\nSet Rejection_Reason__c\nSend Rejection Email", fc=SOFT_ROSE, ec=ROSE, ts=6.9)
    box(ax, 71, 22.8, 25, 7.2, "Status = Accepted\nIncrement Filled Count\nAccept Email", fc=SOFT_GREEN, ec=GREEN, ts=6.9)
    box(ax, 57, 11.2, 39, 6.2, "SkilloraApplicationHandler:\nCreate/Reuse Team__c & Team_Member__c\nMark Developer Unavailable + Team Email", fc=SOFT_TEAL, ec=TEAL, ts=6.8)
    box(ax, 29, 2.5, 42, 5.2, "Persist All Updates & Email_Log__c Entries", fc=SOFT_BLUE, ec=NAVY, ts=7.3)

    arrow(ax, 50, 52, 50, 49.0, color=NAVY)
    arrow(ax, 50, 44, 50, 41.0, color=NAVY)
    arrow(ax, 50, 36, 50, 30.6, color=NAVY)
    arrow(ax, 36, 26.5, 29, 26.5, "No", ROSE, ly=2.0)
    arrow(ax, 64, 26.5, 71, 26.5, "Yes", GREEN, ly=2.0)
    arrow(ax, 83.5, 22.8, 80, 17.4, color=GREEN)
    arrow(ax, 16.5, 22.8, 35, 7.7, color=ROSE)
    arrow(ax, 72, 11.2, 60, 7.7, color=TEAL)
    save(fig, "fig_4_10_fcfs.png")

# 11. Email Notification Workflow
def make_email_workflow():
    fig, ax = new_fig(10.5, 5.8, (0, 105), (0, 58))
    header(ax, "Automated Email Notification & Deduplication Workflow", "Unified dispatcher: SkilloraEmailNotification + Persistent Email_Log__c check", y=55.0, xmax=105)

    triggers = [
        (4, 41, "DeveloperTrigger\n(Welcome + Admin)"),
        (4, 30, "ProjectTrigger\n(Open / Completed)"),
        (4, 19, "ProjectSkillTrigger\n(Skill Added/Updated)"),
        (4, 8,  "DeveloperSkillTrigger\n(Late Dev Skill)")
    ]
    for x, y, lbl in triggers:
        box(ax, x, y, 22, 7.2, lbl, "", fc=SOFT_TEAL, ec=TEAL, ts=7.1, r=0.8)
        arrow(ax, 26, y + 3.6, 33, 28, color=TEAL)

    box(ax, 33, 22, 21, 12, "Persistent Dedup\nEmail_Log__c", "Skip if Status = 'Sent'\nfor (Type, Record, Email)", fc=SOFT_INDIGO, ec=INDIGO, ts=7.3, bs=6.2)
    box(ax, 59, 22, 20, 12, "Template Merge &\nValidation", "7 Classic Templates\nRegex Email Check\nLimits Check", fc=SOFT_BLUE, ec=BLUE, ts=7.3, bs=6.2)
    box(ax, 84, 31, 18, 9, "Messaging.sendEmail\n(allOrNothing=false)", "EMAIL_QUEUE\n(Dev Ed: 15/day)", fc=SOFT_GREEN, ec=GREEN, ts=6.6, bs=6.0)
    box(ax, 84, 14, 18, 9, "Email_Log__c\nAudit Record", "Sent / Failed /\nSkipped + Error Msg", fc=SOFT_AMBER, ec=AMBER, ts=6.9, bs=6.0)

    arrow(ax, 54, 28, 59, 28, "", NAVY)
    arrow(ax, 79, 30, 84, 35.5, "", GREEN)
    arrow(ax, 93, 31, 93, 23, "Result", SLATE, lx=3.8, fs=6.3)
    arrow(ax, 79, 24, 84, 18.5, "Invalid /\nBlank", ROSE, ly=-1.8, fs=5.9)
    save(fig, "fig_4_11_email_workflow.png")

# 12. Availability & Scheduled Workflow
def make_availability():
    fig, ax = new_fig(10.0, 5.8, (0, 100), (0, 58))
    header(ax, "Developer Availability & Scheduled Deadline Workflow", "SkilloraAvailabilityService + Batch + Daily Cron (00:30 IST / 19:00 UTC)", y=55.0)

    box(ax, 5, 40, 26, 8, "Application Accepted /\nAdded to Team", "markDevelopersUnavailable()\n(Active developers only)", fc=SOFT_ROSE, ec=ROSE, ts=7.4, bs=6.3)
    box(ax, 37, 40, 26, 8, "Availability__c =\n'Unavailable'", "Stays Unavailable while\nany ongoing project exists", fc=SOFT_AMBER, ec=AMBER, ts=7.4, bs=6.3)
    box(ax, 69, 40, 26, 8, "Project Completed /\nCancelled / Deadline Edit", "refreshAvailabilityForProjects()", fc=SOFT_BLUE, ec=BLUE, ts=7.1, bs=6.3)

    box(ax, 12, 22, 31, 8.5, "SkilloraAvailabilityScheduler", "Daily Cron: 0 30 0 * * ? (IST)\nLaunches SkilloraAvailabilityBatch", fc=SOFT_INDIGO, ec=INDIGO, ts=7.4, bs=6.3)
    diamond(ax, 69, 26.2, 30, 9.5, "Any Ongoing Project?\n(Status ∉ {Completed, Cancelled}\nAND Deadline ≥ Today or null)", fc=SOFT_AMBER, ec=AMBER, fs=6.2)

    box(ax, 25, 6, 26, 8, "Keep 'Unavailable'", "No premature reactivation\n(Multi-project safe)", fc=SOFT_ROSE, ec=ROSE, ts=7.4, bs=6.3)
    box(ax, 63, 6, 28, 8, "Restore 'Available'", "Only if Profile_Status__c\n= 'Active'", fc=SOFT_GREEN, ec=GREEN, ts=7.4, bs=6.3)

    arrow(ax, 31, 44, 37, 44, "", NAVY)
    arrow(ax, 63, 44, 69, 44, "", BLUE)
    arrow(ax, 82, 40, 74, 31.0, "", BLUE)
    arrow(ax, 43, 26.2, 54, 26.2, "Evaluates", INDIGO, ly=2.2, fs=6.3)
    arrow(ax, 60, 21.5, 42, 14.0, "Yes", ROSE, lx=-2.8, fs=6.6)
    arrow(ax, 74, 21.5, 76, 14.0, "No", GREEN, lx=2.8, fs=6.6)
    save(fig, "fig_4_12_availability.png")

# 13. Actual Apex Code Coverage Chart (from live ApexCodeCoverageAggregate)
def make_coverage():
    data = [
        ("ApplicationTrigger", 100.0),
        ("DeveloperTrigger", 100.0),
        ("SkilloraAvailabilityBatch", 100.0),
        ("SkilloraDeveloperTriggerHandler", 98.0),
        ("ProjectTrigger", 96.0),
        ("ProjectSkillTrigger", 94.4),
        ("SkilloraDashboardController", 94.4),
        ("SkilloraApplicationHandler", 92.9),
        ("SkilloraProjectAllocationHandler", 93.1),
        ("SkilloraMatchingController", 91.7),
        ("SkilloraTeamController", 91.7),
        ("SkilloraEmailNotification", 91.0),
        ("SkilloraAvailabilityService", 90.9),
        ("SkilloraProjectEmailHandler", 90.2),
        ("SkilloraApplicationController", 89.7),
        ("DeveloperSkillTrigger", 88.0),
        ("SkilloraAvailabilityScheduler", 87.5),
        ("SkilloraProjectController", 87.4),
        ("SkilloraTaskController", 75.9),
        ("SkilloraProjectTaskSeeder (util)", 0.0),
    ]
    data.sort(key=lambda x: x[1])
    names = [d[0] for d in data]
    vals = [d[1] for d in data]
    colors = [ROSE if v < 75 else (GREEN if v >= 90 else BLUE) for v in vals]

    fig, ax = plt.subplots(figsize=(9.8, 6.2), dpi=220)
    fig.patch.set_facecolor(WHITE)
    bars = ax.barh(names, vals, color=colors, height=0.68, edgecolor='none', zorder=3)
    ax.axvline(75, color=AMBER, linestyle='--', linewidth=1.6, zorder=4, label='Salesforce 75% Deployment Threshold')
    ax.set_xlim(0, 112)
    ax.grid(axis='x', linestyle=':', color=BORDER, zorder=1)
    ax.set_xlabel('Line Coverage (%)', fontsize=9, fontweight='bold', color=NAVY)
    ax.set_title('Skillora Apex Code Coverage by Component (Live ApexCodeCoverageAggregate, Run 707hg00000Dg7AUAAZ)',
                 fontsize=9.8, fontweight='bold', color=NAVY, pad=12)
    ax.tick_params(axis='y', labelsize=7.5)
    ax.tick_params(axis='x', labelsize=8)
    for bar, v in zip(bars, vals):
        ax.text(v + 1.2, bar.get_y() + bar.get_height()/2, f'{v:.1f}%', va='center', fontsize=6.9, fontweight='bold', color=NAVY)
    ax.legend(loc='lower right', fontsize=7.6, frameon=True, facecolor=WHITE, edgecolor=BORDER)
    save(fig, "fig_6_1_coverage.png")

for fn in [
    make_architecture, make_dfd0, make_dfd1, make_dfd2, make_erd,
    make_use_case, make_activity, make_sequence, make_skill_matching,
    make_fcfs, make_email_workflow, make_availability, make_coverage
]:
    fn()
print("ALL 13 DIAGRAMS GENERATED SUCCESSFULLY.")
