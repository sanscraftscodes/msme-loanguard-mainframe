import os
import shutil
from pptx import Presentation
from pptx.util import Inches, Pt
from pptx.dml.color import RGBColor
from pptx.enum.text import PP_ALIGN, MSO_ANCHOR
from pptx.enum.shapes import MSO_SHAPE

SRC_PPTX = r"C:\Users\hp\.gemini\antigravity\brain\baeebc0b-a817-4d7c-8edd-b7dcd3018315\.user_uploaded\media_1795025639212_63544a73.pptx"
OUT_PPTX = r"c:\Users\hp\Downloads\MSME-LoanGuard-M1-M2_integrated\MSME-LoanGuard-M1-M2_integrated\docs\MSME_LoanGuard_Presentation_Updated.pptx"
ARTIFACT_PPTX = r"C:\Users\hp\.gemini\antigravity\brain\baeebc0b-a817-4d7c-8edd-b7dcd3018315\MSME_LoanGuard_Presentation_Updated.pptx"
ROOT_PPTX = r"c:\Users\hp\Downloads\MSME-LoanGuard-M1-M2_integrated\MSME-LoanGuard-M1-M2_integrated\MSME_LoanGuard_Presentation_Updated.pptx"

VIT_LOGO_PATH = r"vit_logo.png"

# Screenshot paths
SS_FOLDER = r"C:\Users\hp\.gemini\antigravity\brain\baeebc0b-a817-4d7c-8edd-b7dcd3018315\.user_uploaded"
SS_OVERVIEW = os.path.join(SS_FOLDER, "media_1795025792374_53930154.jpg")
SS_JES2 = os.path.join(SS_FOLDER, "media_1795025792551_4bdfb697.jpg")
SS_EWS = os.path.join(SS_FOLDER, "media_1795025792526_08452b9a.jpg")
SS_REPORTS = os.path.join(SS_FOLDER, "media_1795025792413_8bc1ec3a.jpg")

TITLE_COLOR = RGBColor(0x4F, 0x81, 0xBD)
NAVY_COLOR = RGBColor(0x1F, 0x49, 0x7D)
BODY_COLOR = RGBColor(0x0F, 0x17, 0x2A)
WHITE_COLOR = RGBColor(0xFF, 0xFF, 0xFF)
CARD_BG_COLOR = RGBColor(0xDC, 0xE6, 0xF2)
BORDER_COLOR = RGBColor(0x4F, 0x81, 0xBD)
GREEN_ACCENT = RGBColor(0x10, 0x7C, 0x41)

prs = Presentation(SRC_PPTX)

# Helper to add standard header and footer to a newly created slide
def setup_slide_chrome(slide, title_text, slide_num):
    # Title box
    txBox = slide.shapes.add_textbox(304560, 480000, 7700000, 560000)
    tf = txBox.text_frame
    tf.word_wrap = True
    tf.margin_left = tf.margin_top = tf.margin_right = tf.margin_bottom = 0
    p = tf.paragraphs[0]
    p.text = title_text
    p.font.name = "Calibri"
    p.font.size = Pt(28)
    p.font.bold = True
    p.font.color.rgb = TITLE_COLOR

    # VIT Logo
    if os.path.exists(VIT_LOGO_PATH):
        slide.shapes.add_picture(VIT_LOGO_PATH, 8077320, 152280, 723960, 762120)

    # Slide number
    num_box = slide.shapes.add_textbox(6553080, 6356520, 2133720, 365040)
    ntf = num_box.text_frame
    ntf.margin_left = ntf.margin_top = ntf.margin_right = ntf.margin_bottom = 0
    np = ntf.paragraphs[0]
    np.text = str(slide_num)
    np.alignment = PP_ALIGN.RIGHT
    np.font.name = "Calibri"
    np.font.size = Pt(12)
    np.font.color.rgb = NAVY_COLOR

# -------------------------------------------------------------
# 1. CREATE SLIDE 7: Tools, Technologies & Network Architecture
# -------------------------------------------------------------
slide_tech = prs.slides.add_slide(prs.slide_layouts[0])

# Move slide_tech to index 6 (so it becomes Slide 7)
sldIdLst = prs.slides._sldIdLst
tech_elem = sldIdLst[-1]
sldIdLst.remove(tech_elem)
sldIdLst.insert(6, tech_elem)

setup_slide_chrome(slide_tech, "Tools, Technologies & Network Architecture", 7)

# Left Panel: Mainframe Core & Subsystems
# panel background
p_left_bg = slide_tech.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE, 365760, 1143000, 4069080, 2800000)
p_left_bg.fill.solid()
p_left_bg.fill.fore_color.rgb = WHITE_COLOR
p_left_bg.line.color.rgb = BORDER_COLOR
p_left_bg.line.width = Pt(1.5)

# panel header
p_left_head = slide_tech.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE, 365760, 1143000, 4069080, 340000)
p_left_head.fill.solid()
p_left_head.fill.fore_color.rgb = TITLE_COLOR
p_left_head.line.color.rgb = BORDER_COLOR
p_left_head.line.width = Pt(1.5)
htf = p_left_head.text_frame
htf.margin_top = htf.margin_bottom = 0
hp = htf.paragraphs[0]
hp.text = "Mainframe Subsystems & Core Engines"
hp.font.name = "Calibri"
hp.font.size = Pt(13)
hp.font.bold = True
hp.font.color.rgb = WHITE_COLOR

# panel text
tb_left = slide_tech.shapes.add_textbox(420000, 1520000, 3960000, 2380000)
ltf = tb_left.text_frame
ltf.word_wrap = True
ltf.margin_left = ltf.margin_top = ltf.margin_right = ltf.margin_bottom = 0

items_left = [
    ("IBM z/OS (v2.4): ", "Dallas LPAR node S0W1.DAL-EBIS; User HLQ USERHLQ."),
    ("Enterprise COBOL (v6.3/6.4): ", "20 batch programs; exact COMP-3 decimal arithmetic."),
    ("JCL & PROCs: ", "MASTERJB & MASTERMN pipelines, return-code policy (0/4/8/12)."),
    ("VSAM (KSDS): ", "Key-Sequenced Data Sets (LOAN.MASTER key 10, SCHEDULE key 14)."),
    ("DFSORT / ICETOOL: ", "High-performance multi-key sorting and match-merge joins."),
    ("REXX Automation: ", "Dynamic allocation (ALLOCALL), calendar & rerun guards."),
    ("RACF / SAF: ", "Mainframe Security Kernel; role-based dataset access control."),
]

for idx, (head, body) in enumerate(items_left):
    p = ltf.paragraphs[0] if idx == 0 else ltf.add_paragraph()
    p.space_after = Pt(4)
    r1 = p.add_run()
    r1.text = "• " + head
    r1.font.name = "Calibri"
    r1.font.size = Pt(9.5)
    r1.font.bold = True
    r1.font.color.rgb = NAVY_COLOR
    r2 = p.add_run()
    r2.text = body
    r2.font.name = "Calibri"
    r2.font.size = Pt(9.5)
    r2.font.color.rgb = BODY_COLOR

# Right Panel: Modern Toolchain & Network Ports
p_right_bg = slide_tech.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE, 4572000, 1143000, 4206240, 2800000)
p_right_bg.fill.solid()
p_right_bg.fill.fore_color.rgb = WHITE_COLOR
p_right_bg.line.color.rgb = BORDER_COLOR
p_right_bg.line.width = Pt(1.5)

p_right_head = slide_tech.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE, 4572000, 1143000, 4206240, 340000)
p_right_head.fill.solid()
p_right_head.fill.fore_color.rgb = TITLE_COLOR
p_right_head.line.color.rgb = BORDER_COLOR
p_right_head.line.width = Pt(1.5)
rhtf = p_right_head.text_frame
rhtf.margin_top = rhtf.margin_bottom = 0
rhp = rhtf.paragraphs[0]
rhp.text = "Modern Developer Toolchain & Network Ports"
rhp.font.name = "Calibri"
rhp.font.size = Pt(13)
rhp.font.bold = True
rhp.font.color.rgb = WHITE_COLOR

tb_right = slide_tech.shapes.add_textbox(4620000, 1520000, 4100000, 2380000)
rtf = tb_right.text_frame
rtf.word_wrap = True
rtf.margin_left = rtf.margin_top = rtf.margin_right = rtf.margin_bottom = 0

items_right = [
    ("Zowe CLI (v2.x): ", "Command-line tool for z/OS dataset streaming, job submission & spool fetch."),
    ("HTTPS Port 10443: ", "IBM z/OSMF REST API Gateway (s0w1.dal-ebis:10443) powering CLI & Bridge."),
    ("Ports 23 & 992 (SSL): ", "CryptoTerm & TN3270 terminal emulation for TSO/ISPF & SDSF panels."),
    ("VS Code + Zowe Explorer: ", "IDE for COBOL syntax, copybook cross-ref, and remote job submission."),
    ("HTTP Port 5173: ", "Vite dev server hosting CreditLens React 18 / TypeScript financial UI."),
    ("Snapshot API Bridge: ", "Express/Vite mock snapshot server serving batch datasets to dashboard."),
    ("Mainframe-Led Decoupling: ", "Browser never calculates EMI/DPD; strictly displays mainframe results."),
]

for idx, (head, body) in enumerate(items_right):
    p = rtf.paragraphs[0] if idx == 0 else rtf.add_paragraph()
    p.space_after = Pt(4)
    r1 = p.add_run()
    r1.text = "• " + head
    r1.font.name = "Calibri"
    r1.font.size = Pt(9.5)
    r1.font.bold = True
    r1.font.color.rgb = NAVY_COLOR
    r2 = p.add_run()
    r2.text = body
    r2.font.name = "Calibri"
    r2.font.size = Pt(9.5)
    r2.font.color.rgb = BODY_COLOR

# Bottom Wide Panel: Architecture & Execution Topology
p_btm = slide_tech.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE, 365760, 4080000, 8412480, 1850000)
p_btm.fill.solid()
p_btm.fill.fore_color.rgb = CARD_BG_COLOR
p_btm.line.color.rgb = BORDER_COLOR
p_btm.line.width = Pt(1.5)

btf = p_btm.text_frame
btf.word_wrap = True
btf.margin_left = 180000
btf.margin_right = 180000
btf.margin_top = 100000
btf.margin_bottom = 80000

bp0 = btf.paragraphs[0]
bp0.text = "End-to-End Enterprise Topology & Network Flow"
bp0.font.name = "Calibri"
bp0.font.size = Pt(13)
bp0.font.bold = True
bp0.font.color.rgb = NAVY_COLOR
bp0.space_after = Pt(4)

bp1 = btf.add_paragraph()
bp1.space_after = Pt(3)
r = bp1.add_run()
r.text = "1. Development & Submission: "
r.font.bold = True
r.font.color.rgb = NAVY_COLOR
r.font.size = Pt(10)
r = bp1.add_run()
r.text = "Developers edit COBOL & JCL in VS Code -> Zowe CLI authenticates via secure credentials -> submits batch jobs over HTTPS Port 10443 to IBM z/OSMF."
r.font.size = Pt(10)
r.font.color.rgb = BODY_COLOR

bp2 = btf.add_paragraph()
bp2.space_after = Pt(3)
r = bp2.add_run()
r.text = "2. Mainframe Execution: "
r.font.bold = True
r.font.color.rgb = NAVY_COLOR
r.font.size = Pt(10)
r = bp2.add_run()
r.text = "JES2 queues and executes MASTERJB -> COBOL programs process sequential feeds and update VSAM KSDS files -> outputs validated against C1-C10 controls."
r.font.size = Pt(10)
r.font.color.rgb = BODY_COLOR

bp3 = btf.add_paragraph()
r = bp3.add_run()
r.text = "3. Audit & Dashboard Visualization: "
r.font.bold = True
r.font.color.rgb = NAVY_COLOR
r.font.size = Pt(10)
r = bp3.add_run()
r.text = "Batch spools & authoritative datasets are pulled via z/OSMF -> served to CreditLens Dashboard (Port 5173) for real-time portfolio, EWS risk & report inspection."
r.font.size = Pt(10)
r.font.color.rgb = BODY_COLOR


# -------------------------------------------------------------
# 2. CREATE SLIDE 18: CreditLens Dashboard - Portfolio & JES2
# -------------------------------------------------------------
slide_ss1 = prs.slides.add_slide(prs.slide_layouts[0])
setup_slide_chrome(slide_ss1, "CreditLens Dashboard: Portfolio Overview & JES2 Job Spool", 18)

# Row 1: Portfolio Overview
# Image on left
slide_ss1.shapes.add_picture(SS_OVERVIEW, 365760, 1180000, 5000000, 2350000)
# Border around image
b1 = slide_ss1.shapes.add_shape(MSO_SHAPE.RECTANGLE, 365760, 1180000, 5000000, 2350000)
b1.fill.background()
b1.line.color.rgb = BORDER_COLOR
b1.line.width = Pt(1.5)

# Card on right
c1_bg = slide_ss1.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE, 5500000, 1180000, 3278240, 2350000)
c1_bg.fill.solid()
c1_bg.fill.fore_color.rgb = WHITE_COLOR
c1_bg.line.color.rgb = BORDER_COLOR
c1_bg.line.width = Pt(1.5)

c1_head = slide_ss1.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE, 5500000, 1180000, 3278240, 320000)
c1_head.fill.solid()
c1_head.fill.fore_color.rgb = TITLE_COLOR
c1_head.line.color.rgb = BORDER_COLOR
c1_head.line.width = Pt(1.5)
ch1 = c1_head.text_frame
ch1.margin_top = ch1.margin_bottom = 0
chp1 = ch1.paragraphs[0]
chp1.text = "Executive Portfolio Overview (M5)"
chp1.font.name = "Calibri"
chp1.font.size = Pt(11)
chp1.font.bold = True
chp1.font.color.rgb = WHITE_COLOR

tb_c1 = slide_ss1.shapes.add_textbox(5550000, 1530000, 3180000, 1950000)
c1_tf = tb_c1.text_frame
c1_tf.word_wrap = True
c1_tf.margin_left = c1_tf.margin_top = c1_tf.margin_right = c1_tf.margin_bottom = 0

c1_items = [
    ("z/OS Connection: ", "Live bridge to IBM z/OS (Node: S0W1.DAL-EBIS) over Port 10443 (z/OSMF)."),
    ("Portfolio Scale: ", "Rs 35.82 Crore total outstanding across 169 approved MSME loans."),
    ("Asset Quality: ", "2 NPA accounts flagged (DPD > 90); 5 active EWS risk alerts monitored."),
    ("Reconciliation: ", "169 Approved, 294 Conditional, 37 Referred; 5,052 EMI rows generated."),
    ("Integrity Controls: ", "Controls C1 to C10 evaluated at 100% PASS with zero ledger variance."),
]
for idx, (h, b) in enumerate(c1_items):
    p = c1_tf.paragraphs[0] if idx == 0 else c1_tf.add_paragraph()
    p.space_after = Pt(2)
    r1 = p.add_run()
    r1.text = "• " + h
    r1.font.name = "Calibri"
    r1.font.size = Pt(8.5)
    r1.font.bold = True
    r1.font.color.rgb = NAVY_COLOR
    r2 = p.add_run()
    r2.text = b
    r2.font.name = "Calibri"
    r2.font.size = Pt(8.5)
    r2.font.color.rgb = BODY_COLOR


# Row 2: JES2 Job Spool
slide_ss1.shapes.add_picture(SS_JES2, 365760, 3700000, 5000000, 2350000)
b2 = slide_ss1.shapes.add_shape(MSO_SHAPE.RECTANGLE, 365760, 3700000, 5000000, 2350000)
b2.fill.background()
b2.line.color.rgb = BORDER_COLOR
b2.line.width = Pt(1.5)

c2_bg = slide_ss1.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE, 5500000, 3700000, 3278240, 2350000)
c2_bg.fill.solid()
c2_bg.fill.fore_color.rgb = WHITE_COLOR
c2_bg.line.color.rgb = BORDER_COLOR
c2_bg.line.width = Pt(1.5)

c2_head = slide_ss1.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE, 5500000, 3700000, 3278240, 320000)
c2_head.fill.solid()
c2_head.fill.fore_color.rgb = TITLE_COLOR
c2_head.line.color.rgb = BORDER_COLOR
c2_head.line.width = Pt(1.5)
ch2 = c2_head.text_frame
ch2.margin_top = ch2.margin_bottom = 0
chp2 = ch2.paragraphs[0]
chp2.text = "JES2 Job Spool & Execution Console"
chp2.font.name = "Calibri"
chp2.font.size = Pt(11)
chp2.font.bold = True
chp2.font.color.rgb = WHITE_COLOR

tb_c2 = slide_ss1.shapes.add_textbox(5550000, 4050000, 3180000, 1950000)
c2_tf = tb_c2.text_frame
c2_tf.word_wrap = True
c2_tf.margin_left = c2_tf.margin_top = c2_tf.margin_right = c2_tf.margin_bottom = 0

c2_items = [
    ("Zowe CLI Subsystem: ", "Real-time query to JES2 Job Subsystem for Owner USERHLQ."),
    ("Executed Batch Jobs: ", "M5TST (JOB04108 CC 0000), CMPRACF (JOB04125 CC 0000)."),
    ("Integration Suites: ", "M3M4CMP (JOB04101 CC 0000), RACFTST (JOB04131 CC 0004)."),
    ("Procs Configured: ", "MASTERJB, M5TST, CMPRACF, RACFTST partitioned under USERHLQ.JCL."),
    ("Abend-Free Spool: ", "Zero system abends (S0C4/S0C7); condition codes satisfy bank audit SLA."),
]
for idx, (h, b) in enumerate(c2_items):
    p = c2_tf.paragraphs[0] if idx == 0 else c2_tf.add_paragraph()
    p.space_after = Pt(2)
    r1 = p.add_run()
    r1.text = "• " + h
    r1.font.name = "Calibri"
    r1.font.size = Pt(8.5)
    r1.font.bold = True
    r1.font.color.rgb = NAVY_COLOR
    r2 = p.add_run()
    r2.text = b
    r2.font.name = "Calibri"
    r2.font.size = Pt(8.5)
    r2.font.color.rgb = BODY_COLOR


# -------------------------------------------------------------
# 3. CREATE SLIDE 19: CreditLens Dashboard - EWS & Reports
# -------------------------------------------------------------
slide_ss2 = prs.slides.add_slide(prs.slide_layouts[0])
setup_slide_chrome(slide_ss2, "CreditLens Dashboard: Risk Engine & Authoritative Reports", 19)

# Row 1: Early Warning System (EWS)
slide_ss2.shapes.add_picture(SS_EWS, 365760, 1180000, 5000000, 2350000)
b3 = slide_ss2.shapes.add_shape(MSO_SHAPE.RECTANGLE, 365760, 1180000, 5000000, 2350000)
b3.fill.background()
b3.line.color.rgb = BORDER_COLOR
b3.line.width = Pt(1.5)

c3_bg = slide_ss2.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE, 5500000, 1180000, 3278240, 2350000)
c3_bg.fill.solid()
c3_bg.fill.fore_color.rgb = WHITE_COLOR
c3_bg.line.color.rgb = BORDER_COLOR
c3_bg.line.width = Pt(1.5)

c3_head = slide_ss2.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE, 5500000, 1180000, 3278240, 320000)
c3_head.fill.solid()
c3_head.fill.fore_color.rgb = TITLE_COLOR
c3_head.line.color.rgb = BORDER_COLOR
c3_head.line.width = Pt(1.5)
ch3 = c3_head.text_frame
ch3.margin_top = ch3.margin_bottom = 0
chp3 = ch3.paragraphs[0]
chp3.text = "Early Warning System (EWS Engine - M4)"
chp3.font.name = "Calibri"
chp3.font.size = Pt(11)
chp3.font.bold = True
chp3.font.color.rgb = WHITE_COLOR

tb_c3 = slide_ss2.shapes.add_textbox(5550000, 1530000, 3180000, 1950000)
c3_tf = tb_c3.text_frame
c3_tf.word_wrap = True
c3_tf.margin_left = c3_tf.margin_top = c3_tf.margin_right = c3_tf.margin_bottom = 0

c3_items = [
    ("Engine Scope: ", "EWSENG & ALRTMGR programs evaluated all 169 active loan accounts."),
    ("Portfolio Distribution: ", "162 Green (Normal), 5 Amber (Watchlist), 2 Red (High Risk)."),
    ("Monitored Triggers: ", "Detects turnover drops > 15% in GSTR-3B filings, DPD > 30, and EMI bounces."),
    ("Member 3 Integration: ", "Flags LN00000030 for GSTR-2B ITC Mismatch > 20% & Circular Trading."),
    ("SLA & Lifecycle: ", "Server-side state machine (OPEN -> INVESTIGATING -> ESCALATED / CLOSED)."),
]
for idx, (h, b) in enumerate(c3_items):
    p = c3_tf.paragraphs[0] if idx == 0 else c3_tf.add_paragraph()
    p.space_after = Pt(2)
    r1 = p.add_run()
    r1.text = "• " + h
    r1.font.name = "Calibri"
    r1.font.size = Pt(8.5)
    r1.font.bold = True
    r1.font.color.rgb = NAVY_COLOR
    r2 = p.add_run()
    r2.text = b
    r2.font.name = "Calibri"
    r2.font.size = Pt(8.5)
    r2.font.color.rgb = BODY_COLOR


# Row 2: Authoritative Mainframe Reports
slide_ss2.shapes.add_picture(SS_REPORTS, 365760, 3700000, 5000000, 2350000)
b4 = slide_ss2.shapes.add_shape(MSO_SHAPE.RECTANGLE, 365760, 3700000, 5000000, 2350000)
b4.fill.background()
b4.line.color.rgb = BORDER_COLOR
b4.line.width = Pt(1.5)

c4_bg = slide_ss2.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE, 5500000, 3700000, 3278240, 2350000)
c4_bg.fill.solid()
c4_bg.fill.fore_color.rgb = WHITE_COLOR
c4_bg.line.color.rgb = BORDER_COLOR
c4_bg.line.width = Pt(1.5)

c4_head = slide_ss2.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE, 5500000, 3700000, 3278240, 320000)
c4_head.fill.solid()
c4_head.fill.fore_color.rgb = TITLE_COLOR
c4_head.line.color.rgb = BORDER_COLOR
c4_head.line.width = Pt(1.5)
ch4 = c4_head.text_frame
ch4.margin_top = ch4.margin_bottom = 0
chp4 = ch4.paragraphs[0]
chp4.text = "Authoritative Mainframe Reports (M2 - M5)"
chp4.font.name = "Calibri"
chp4.font.size = Pt(11)
chp4.font.bold = True
chp4.font.color.rgb = WHITE_COLOR

tb_c4 = slide_ss2.shapes.add_textbox(5550000, 4050000, 3180000, 1950000)
c4_tf = tb_c4.text_frame
c4_tf.word_wrap = True
c4_tf.margin_left = c4_tf.margin_top = c4_tf.margin_right = c4_tf.margin_bottom = 0

c4_items = [
    ("Official Deliverables: ", "Official outputs produced by z/OS Enterprise COBOL programs."),
    ("Member 3 (Sanskriti): ", "RPT301 (ITC Risk Analysis, 6,000 invoices) & RPT302 (Circular Trading)."),
    ("Member 2 Deliverables: ", "RPT201 (Portfolio & Disbursement Register) & RPT202 (Overdue Ageing)."),
    ("Member 5 Governance: ", "RPT501 (Executive MIS), RPT502 (C1-C10 Balancing Cert), & RACFOUT log."),
    ("Audit Evidence: ", "Every report verified against physical spool datasets with CC 0000 / CC 0004."),
]
for idx, (h, b) in enumerate(c4_items):
    p = c4_tf.paragraphs[0] if idx == 0 else c4_tf.add_paragraph()
    p.space_after = Pt(2)
    r1 = p.add_run()
    r1.text = "• " + h
    r1.font.name = "Calibri"
    r1.font.size = Pt(8.5)
    r1.font.bold = True
    r1.font.color.rgb = NAVY_COLOR
    r2 = p.add_run()
    r2.text = b
    r2.font.name = "Calibri"
    r2.font.size = Pt(8.5)
    r2.font.color.rgb = BODY_COLOR


# -------------------------------------------------------------
# 4. UPDATE ALL SLIDE NUMBERS SEQUENTIALLY
# -------------------------------------------------------------
print(f"Total slides after additions: {len(prs.slides)}")
for idx, s in enumerate(prs.slides):
    slide_num_str = str(idx + 1)
    for shape in s.shapes:
        if "Number" in shape.name or shape.name == "Slide Number Placeholder 2" or shape.name == "Slide Number Placeholder 3":
            if shape.has_text_frame:
                shape.text_frame.text = slide_num_str
                # Keep font styling
                p = shape.text_frame.paragraphs[0]
                p.font.name = "Calibri"
                p.font.size = Pt(12)
                p.font.color.rgb = NAVY_COLOR
                p.alignment = PP_ALIGN.RIGHT

# Save presentation
prs.save(OUT_PPTX)
prs.save(ARTIFACT_PPTX)
prs.save(ROOT_PPTX)
print("Saved updated presentation to:")
print(f"1. {OUT_PPTX}")
print(f"2. {ARTIFACT_PPTX}")
print(f"3. {ROOT_PPTX}")
